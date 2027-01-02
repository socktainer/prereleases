import Foundation
import Testing

@testable import socktainer

/// `GET /images/{name}/json` has dockerd's shape: what an image does not set is left out, the
/// tag time is always a time, and an image pulled through socktainer says where it came from.
struct ImageInspectShapeTests {
    private func inspect(config: ImageConfig?, comment: String = "", variant: String? = nil, identity: ImageIdentity? = nil) -> RESTImageInspect {
        var image = RESTImageInspect(
            Id: "sha256:abc", Descriptor: nil, Manifests: nil, RepoTags: ["alpine:latest"], RepoDigests: ["alpine@sha256:abc"], Parent: "",
            Comment: comment, Created: "2026-01-01T00:00:00Z", DockerVersion: "", Author: "", Config: config, Architecture: "arm64",
            Variant: variant, Os: "linux", OsVersion: nil, Size: 1, GraphDriver: nil, RootFS: nil, Metadata: .init(LastTagTime: nil))
        image.Identity = identity
        return image
    }

    private func json<T: Encodable>(_ value: T) throws -> [String: Any] {
        try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(value)) as? [String: Any])
    }

    @Test func whatAnImageDoesNotSetIsLeftOut() throws {
        let reply = try json(inspect(config: nil))
        #expect(Set(reply.keys) == ["Id", "RepoTags", "RepoDigests", "Created", "Architecture", "Os", "Size", "Metadata"])
    }

    @Test func whatItSetsIsThere() throws {
        let reply = try json(inspect(config: nil, comment: "committed", variant: "v8"))
        #expect(reply["Comment"] as? String == "committed")
        #expect(reply["Variant"] as? String == "v8")
    }

    @Test func theTagTimeIsAlwaysATime() throws {
        let metadata = try #require(try json(inspect(config: nil))["Metadata"] as? [String: Any])
        #expect(metadata["LastTagTime"] as? String == "0001-01-01T00:00:00Z", "Docker's zero time for a time that is not known")
        #expect(try json(ImageMetadata(LastTagTime: "2026-01-02T03:04:05Z"))["LastTagTime"] as? String == "2026-01-02T03:04:05Z")
    }

    @Test func anEmptyConfigFieldIsLeftOut() throws {
        let config = ImageConfig(
            User: "", ExposedPorts: [:], Env: ["PATH=/bin"], Cmd: ["sh"], Healthcheck: nil, ArgsEscaped: nil, Volumes: [:], WorkingDir: "",
            Entrypoint: [], OnBuild: nil, Labels: [:], StopSignal: nil, Shell: nil)
        #expect(Set(try json(config).keys) == ["Env", "Cmd"])
    }

    @Test func aSetConfigFieldIsThere() throws {
        let config = ImageConfig(
            User: "nobody", ExposedPorts: nil, Env: nil, Cmd: nil, Healthcheck: nil, ArgsEscaped: nil, Volumes: nil, WorkingDir: "/srv",
            Entrypoint: ["/entry"], OnBuild: nil, Labels: ["a": "b"], StopSignal: "SIGTERM", Shell: nil)
        #expect(Set(try json(config).keys) == ["User", "WorkingDir", "Entrypoint", "Labels", "StopSignal"])
    }

    // MARK: - Identity

    @Test func aPulledImageSaysWhereItCameFrom() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("pulled-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let pulled = PulledImages()
        await pulled.configure(storageDirectory: directory)
        #expect(await pulled.identity(of: "sha256:abc") == nil, "an image that was not pulled here has none")

        await pulled.record(digest: "sha256:abc", reference: "docker.io/library/alpine:latest")
        await pulled.record(digest: "sha256:abc", reference: "docker.io/library/alpine:3")
        await pulled.record(digest: "sha256:abc", reference: "quay.io/mirror/alpine@sha256:abc")
        let identity = try #require(await pulled.identity(of: "sha256:abc"))
        #expect(identity.Pull.map(\.Repository) == ["docker.io/library/alpine", "quay.io/mirror/alpine"], "each repository once")

        // A restart finds it again.
        let restarted = PulledImages()
        await restarted.configure(storageDirectory: directory)
        #expect(await restarted.identity(of: "sha256:abc")?.Pull.count == 2)

        let reply = try json(inspect(config: nil, identity: identity))
        #expect(((reply["Identity"] as? [String: Any])?["Pull"] as? [[String: Any]])?.first?["Repository"] as? String == "docker.io/library/alpine")
    }

    @Test func theRepositoryOfAReference() {
        #expect(PulledImages.repository(of: "docker.io/library/alpine:latest") == "docker.io/library/alpine")
        #expect(PulledImages.repository(of: "localhost:5000/app:1") == "localhost:5000/app")
        #expect(PulledImages.repository(of: "localhost:5000/app") == "localhost:5000/app")
        #expect(PulledImages.repository(of: "quay.io/a/b@sha256:abc") == "quay.io/a/b")
    }

    // MARK: - Descriptor annotations

    @Test func theNamesAStoreGivesAnImageAreNotItsAnnotations() {
        let stored = ["io.containerd.image.name": "docker.io/library/x:v1", "org.opencontainers.image.ref.name": "v1", "org.example.team": "blue"]
        #expect(ImageListFilter.withoutStoreNames(stored) == ["org.example.team": "blue"])
        #expect(ImageListFilter.withoutStoreNames(["com.apple.containerization.image.name": "x"]) == nil, "nothing left: no annotations")
        #expect(ImageListFilter.withoutStoreNames(nil) == nil)
    }
}
