import ContainerResource
import ContainerizationOCI
import Foundation
import Testing

@testable import socktainer

/// The container list and its endpoints carry the fields dockerd's do: every key of an
/// endpoint, the health, the image's manifest descriptor, and the annotations set at create.
struct ContainerListShapeTests {
    private func json<T: Encodable>(_ value: T) throws -> [String: Any] {
        try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(value)) as? [String: Any])
    }

    // MARK: - Endpoint settings

    @Test func anEndpointAlwaysHasEveryKey() throws {
        let endpoint = try json(ContainerEndpointSettings.configured(networkID: "mynet", aliases: []))
        let expected: Set<String> = [
            "IPAMConfig", "Links", "Aliases", "DNSNames", "DriverOpts", "NetworkID", "EndpointID", "Gateway", "IPAddress", "IPPrefixLen",
            "IPv6Gateway", "GlobalIPv6Address", "GlobalIPv6PrefixLen", "MacAddress", "GwPriority",
        ]
        #expect(Set(endpoint.keys) == expected)
        #expect(endpoint["NetworkID"] as? String == "mynet")
        // What is not known is empty, not absent.
        #expect(endpoint["IPAddress"] as? String == "")
        #expect(endpoint["IPPrefixLen"] as? Int == 0)
        #expect(endpoint["GwPriority"] as? Int == 0)
        #expect(endpoint["IPAMConfig"] is NSNull)
    }

    @Test func anEndpointStillDecodesFromACreateRequest() throws {
        let decoded = try JSONDecoder().decode(ContainerEndpointSettings.self, from: Data(#"{"Aliases":["web"],"NetworkID":"n"}"#.utf8))
        #expect(decoded.Aliases == ["web"])
        #expect(decoded.NetworkID == "n")
        #expect(decoded.IPAddress == nil)
    }

    // MARK: - Image manifest descriptor

    @Test func theImageManifestDescriptorCarriesThePlatformAndItsAnnotations() throws {
        let container = try makeContainerSnapshot(nativeId: "web", networks: [], labels: [:])
        let plain = ContainerListRoute.imageManifestDescriptor(of: container)
        #expect(plain.digest == container.configuration.image.digest)
        #expect(plain.platform?.os == container.configuration.platform.os)
        #expect(plain.platform?.architecture == container.configuration.platform.architecture)

        let annotated = ContainerListRoute.imageManifestDescriptor(of: container, annotations: ["org.opencontainers.image.version": "3"])
        #expect(annotated.annotations == ["org.opencontainers.image.version": "3"])
    }

    @Test func theManifestOfAPlatformIsFoundInTheIndex() {
        let manifest = { (os: String, architecture: String, annotations: [String: String]?) in
            Descriptor(
                mediaType: "application/vnd.oci.image.manifest.v1+json", digest: "sha256:\(architecture)", size: 1, annotations: annotations,
                platform: Platform(arch: architecture, os: os))
        }
        let manifests = [manifest("linux", "amd64", ["a": "amd"]), manifest("linux", "arm64", ["a": "arm"]), manifest("unknown", "unknown", nil)]
        #expect(ImageManifestAnnotations.manifest(for: Platform(arch: "arm64", os: "linux"), in: manifests)?.annotations == ["a": "arm"])
        #expect(ImageManifestAnnotations.manifest(for: Platform(arch: "riscv64", os: "linux"), in: manifests) == nil)
    }

    // MARK: - Annotations

    @Test func annotationsAreKeptInALabelAndReadBack() throws {
        let value = try #require(ContainerCreateRoute.annotationsLabelValue(for: ["b": "2", "a": "1"]))
        #expect(value == #"{"a":"1","b":"2"}"#)
        #expect(ContainerCreateRoute.annotations(from: [ContainerCreateRoute.annotationsLabel: value]) == ["a": "1", "b": "2"])
        #expect(ContainerCreateRoute.annotationsLabelValue(for: nil) == nil)
        #expect(ContainerCreateRoute.annotationsLabelValue(for: [:]) == nil)
        #expect(ContainerCreateRoute.annotations(from: [:]) == nil)
    }

    @Test func theAnnotationFilterMatchesAKeyOrAKeyAndValue() throws {
        let label = try #require(ContainerCreateRoute.annotationsLabelValue(for: ["team": "blue", "tier": "1"]))
        let containers = [
            try makeContainerSnapshot(nativeId: "annotated", networks: [], labels: [ContainerCreateRoute.annotationsLabel: label]),
            try makeContainerSnapshot(nativeId: "plain", networks: [], labels: [:]),
        ]
        let ids = { (values: [String]) in ClientContainerService.applyFilters(containers, filters: ["annotation": values]).map(\.id) }
        #expect(ids(["team"]) == ["annotated"])
        #expect(ids(["team=blue"]) == ["annotated"])
        #expect(ids(["team=blue", "tier=1"]) == ["annotated"], "every one has to match")
        #expect(ids(["team=red"]).isEmpty)
        #expect(ids(["team=blue", "tier=2"]).isEmpty)
        #expect(ids(["none"]).isEmpty)
    }

    @Test func annotationIsAnAcceptedFilterKey() throws {
        let parsed = try DockerContainerFilterUtility.parseContainerFilters(filtersParam: #"{"annotation":["a=b"]}"#, logger: .init(label: "test"))
        #expect(parsed == ["annotation": ["a=b"]])
    }

    // MARK: - Health

    @Test func theHealthSummaryHasMobysTwoKeys() throws {
        #expect(Set(try json(ContainerHealthSummary(Status: "none", FailingStreak: 0)).keys) == ["Status", "FailingStreak"])
    }
}
