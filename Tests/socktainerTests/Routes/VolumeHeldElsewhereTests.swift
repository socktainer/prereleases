import ContainerResource
import Testing

@testable import socktainer

/// A start Virtualization refuses for its storage is explained when the cause is a named
/// volume another running container has mounted (issue #671).
struct VolumeHeldElsewhereTests {
    private func container(_ id: String, volumes: [String], status: RuntimeStatus = .running) throws -> ContainerSnapshot {
        var snapshot = try makeContainerSnapshot(nativeId: id, networks: [], labels: [:], status: status)
        snapshot.configuration.mounts =
            volumes.map { Filesystem.volume(name: $0, format: "ext4", source: "/volumes/\($0)/volume.img", destination: "/\($0)", options: []) }
            + [Filesystem.virtiofs(source: "/host", destination: "/host", options: [])]
        return snapshot
    }

    @Test func namesTheVolumeAndTheRunningContainerThatHoldsIt() throws {
        let running = [try container("db", volumes: ["other"]), try container("app", volumes: ["cache", "data"])]
        let held = ContainerStartRoute.volumeHeldElsewhere(by: running, neededBy: try container("job", volumes: ["data"], status: .stopped))
        #expect(held?.volume == "data")
        #expect(held?.holder == "app")
    }

    @Test func nothingIsHeldWithoutASharedVolume() throws {
        let job = try container("job", volumes: ["data"], status: .stopped)
        #expect(ContainerStartRoute.volumeHeldElsewhere(by: [try container("db", volumes: ["other"])], neededBy: job) == nil)
        #expect(ContainerStartRoute.volumeHeldElsewhere(by: [try container("old", volumes: ["data"], status: .stopped)], neededBy: job) == nil, "a stopped container holds nothing")
        #expect(ContainerStartRoute.volumeHeldElsewhere(by: [try container("job", volumes: ["data"])], neededBy: job) == nil, "not itself")
        #expect(ContainerStartRoute.volumeHeldElsewhere(by: [try container("db", volumes: [])], neededBy: try container("web", volumes: [])) == nil, "a shared bind mount is fine")
    }

    @Test func recognisesVirtualizationsRefusal() {
        struct Refusal: Error, CustomStringConvertible { let description: String }
        #expect(ContainerStartRoute.isInvalidStorageAttachment(Refusal(description: #"VZErrorDomain Code=2 "The storage device attachment is invalid.""#)))
        #expect(!ContainerStartRoute.isInvalidStorageAttachment(Refusal(description: "network not found")))
    }
}
