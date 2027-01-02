import ContainerResource
import Testing

@testable import socktainer

/// Inspect reports the container's memory and CPUs in `HostConfig` (issue #630):
/// `docker inspect -f '{{.HostConfig.Memory}}'` failed on a missing key.
struct InspectResourcesTests {
    @Test func memoryAndCpusOfTheContainer() throws {
        var snapshot = try makeContainerSnapshot(nativeId: "web", networks: [], labels: [:])
        snapshot.configuration.resources.memoryInBytes = 268_435_456
        snapshot.configuration.resources.cpus = 2

        #expect(ContainerInspectRoute.hostConfigMemory(snapshot.configuration.resources) == 268_435_456)
        #expect(ContainerInspectRoute.hostConfigNanoCpus(snapshot.configuration.resources) == 2_000_000_000)
    }

    @Test func theyReachTheEncodedHostConfig() throws {
        let hostConfig = HostConfig(memory: 268_435_456, nanoCpus: 2_000_000_000)
        #expect(hostConfig.Memory == 268_435_456)
        #expect(hostConfig.NanoCpus == 2_000_000_000)
        // Left out, as before, where they are not given (a create request echoes none).
        #expect(HostConfig().Memory == nil && HostConfig().NanoCpus == nil)
    }
}
