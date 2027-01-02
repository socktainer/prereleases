import ContainerResource
import Foundation
import Testing

@testable import socktainer

/// Small replies have moby's shape: the keys it always sends are there when empty, and the
/// keys it does not send are not. Each of these differed from dockerd in the TCK's comparison.
struct ReplyShapeTests {
    private func json<T: Encodable>(_ value: T) throws -> [String: Any] {
        try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(value)) as? [String: Any])
    }

    @Test func aPruneThatRemovedNothingStillListsNothing() throws {
        let cache = try json(RESTBuildPruneResponse(CachesDeleted: [], SpaceReclaimed: 0))
        #expect((cache["CachesDeleted"] as? [String]) == [])
        let images = try json(RESTImagePruneResponse(ImagesDeleted: [], SpaceReclaimed: 0))
        #expect((images["ImagesDeleted"] as? [Any])?.isEmpty == true)
    }

    @Test func aNetworkPruneReplyHasTheDeletedNetworksOnly() {
        #expect(Set(NetworkPruneRoute.reply(deleted: ["a"]).keys) == ["NetworksDeleted"])
    }

    @Test func aVolumeHasNoUsageDataOutsideSystemDf() throws {
        let volume = ClientVolumeService.convert(ContainerResource.VolumeConfiguration(name: "v", source: "/tmp/v", labels: [:]))
        #expect(volume.UsageData == nil)
        #expect(try json(volume)["UsageData"] == nil)
    }

    private func execInspect(exitCode: Int?, user: String?) -> RESTExecInspect {
        RESTExecInspect(
            ID: "e", Running: exitCode == nil, ExitCode: exitCode,
            ProcessConfig: .init(privileged: false, user: user, tty: false, entrypoint: "sh", arguments: ["-c", "true"]),
            OpenStdin: false, OpenStderr: true, OpenStdout: true, CanRemove: true, ContainerID: "c", DetachKeys: "", Pid: 0)
    }

    @Test func anExecThatHasNotExitedHasANullExitCode() throws {
        let running = try json(execInspect(exitCode: nil, user: nil))
        #expect(running["ExitCode"] is NSNull, "the key is there, null, as in moby's reply")
        #expect(running["Pid"] as? Int == 0)
        #expect(try json(execInspect(exitCode: 3, user: nil))["ExitCode"] as? Int == 3)
    }

    @Test func anExecProcessConfigHasMobysKeys() throws {
        let plain = try #require(try json(execInspect(exitCode: 0, user: nil))["ProcessConfig"] as? [String: Any])
        #expect(Set(plain.keys) == ["privileged", "tty", "entrypoint", "arguments"])
        let asUser = try #require(try json(execInspect(exitCode: 0, user: "nobody"))["ProcessConfig"] as? [String: Any])
        #expect(asUser["user"] as? String == "nobody")
    }
}
