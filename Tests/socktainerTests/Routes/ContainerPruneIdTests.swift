import ContainerResource
import Testing

@testable import socktainer

/// `POST /containers/prune` lists the Docker ids of what it removed, not the native ids
/// (the container names) the client reports (issue #615).
struct ContainerPruneIdTests {
    @Test func aPrunedContainerIsReportedByItsDockerId() throws {
        let snapshot = try makeContainerSnapshot(nativeId: "web", networks: [], labels: [:])
        let hexId = DockerContainerID.hexId(for: snapshot)
        // The route indexes its pre-prune listing by both ids.
        let snapshots = ["web": snapshot, hexId: snapshot]

        #expect(ContainerPruneRoute.dockerId(of: "web", in: snapshots) == hexId)
        #expect(hexId.count == 64 && hexId != "web")
    }

    @Test func aContainerMissingFromTheListingKeepsItsNativeId() {
        #expect(ContainerPruneRoute.dockerId(of: "created-meanwhile", in: [:]) == "created-meanwhile")
    }
}
