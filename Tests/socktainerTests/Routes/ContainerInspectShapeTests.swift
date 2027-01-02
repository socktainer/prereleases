import ContainerResource
import Foundation
import Testing

@testable import socktainer

/// `GET /containers/{id}/json` has dockerd's shape: `HostConfig` and `Config` always carry
/// the keys moby sends, with a zero value for what is not set, and leave out the rest.
struct ContainerInspectShapeTests {
    private func json<T: Encodable>(_ value: T) throws -> [String: Any] {
        try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(value)) as? [String: Any])
    }

    // MARK: - HostConfig

    @Test func hostConfigAlwaysHasMobysKeys() throws {
        let hostConfig = try json(HostConfig())
        let always: Set<String> = [
            "AutoRemove", "Binds", "BlkioDeviceReadBps", "BlkioDeviceReadIOps", "BlkioDeviceWriteBps", "BlkioDeviceWriteIOps", "BlkioWeight",
            "BlkioWeightDevice", "CapAdd", "CapDrop", "Cgroup", "CgroupParent", "CgroupnsMode", "ConsoleSize", "ContainerIDFile", "CpuCount",
            "CpuPercent", "CpuPeriod", "CpuQuota", "CpuRealtimePeriod", "CpuRealtimeRuntime", "CpuShares", "CpusetCpus", "CpusetMems",
            "DeviceCgroupRules", "DeviceRequests", "Devices", "Dns", "DnsOptions", "DnsSearch", "ExtraHosts", "GroupAdd", "IOMaximumBandwidth",
            "IOMaximumIOps", "IpcMode", "Isolation", "Links", "LogConfig", "MaskedPaths", "Memory", "MemoryReservation", "MemorySwap",
            "MemorySwappiness", "NanoCpus", "NetworkMode", "OomKillDisable", "OomScoreAdj", "PidMode", "PidsLimit", "PortBindings", "Privileged",
            "PublishAllPorts", "ReadonlyPaths", "ReadonlyRootfs", "RestartPolicy", "Runtime", "SecurityOpt", "ShmSize", "UTSMode", "Ulimits",
            "UsernsMode", "VolumeDriver", "VolumesFrom",
        ]
        #expect(Set(hostConfig.keys) == always)
        // The zero value, not a missing key.
        #expect(hostConfig["Binds"] is NSNull)
        #expect(hostConfig["Memory"] as? Int == 0)
        #expect(hostConfig["Privileged"] as? Bool == false)
        #expect(hostConfig["NetworkMode"] as? String == "default")
        #expect((hostConfig["PortBindings"] as? [String: Any])?.isEmpty == true)
        #expect((hostConfig["RestartPolicy"] as? [String: Any])?["MaximumRetryCount"] as? Int == 0)
        #expect(hostConfig["ConsoleSize"] as? [Int] == [0, 0])
    }

    @Test func hostConfigCarriesWhatIsSet() throws {
        let hostConfig = try json(
            HostConfig(
                networkMode: "mynet", restartPolicy: RestartPolicy(Name: "always", MaximumRetryCount: nil), autoRemove: true, memory: 268_435_456,
                nanoCpus: 2_000_000_000, annotations: ["team": "blue"], binds: ["data:/data:ro"], oomKillDisable: false, readonlyRootfs: true,
                maskedPaths: ["/proc/kcore"], readonlyPaths: ["/proc/sys"]))
        #expect(hostConfig["NetworkMode"] as? String == "mynet")
        #expect((hostConfig["RestartPolicy"] as? [String: Any])?["Name"] as? String == "always")
        #expect(hostConfig["AutoRemove"] as? Bool == true)
        #expect(hostConfig["Memory"] as? Int == 268_435_456)
        #expect(hostConfig["Binds"] as? [String] == ["data:/data:ro"])
        #expect(hostConfig["OomKillDisable"] as? Bool == false)
        #expect(hostConfig["ReadonlyRootfs"] as? Bool == true)
        #expect(hostConfig["MaskedPaths"] as? [String] == ["/proc/kcore"])
        #expect((hostConfig["Annotations"] as? [String: String]) == ["team": "blue"], "sent when there are some")
    }

    @Test func aCreateRequestStillDecodes() throws {
        let decoded = try JSONDecoder().decode(HostConfig.self, from: Data(#"{"Binds":["v:/data"],"Memory":1024,"Annotations":{"a":"b"}}"#.utf8))
        #expect(decoded.Binds == ["v:/data"])
        #expect(decoded.Memory == 1024)
        #expect(decoded.Annotations == ["a": "b"])
        #expect(decoded.NetworkMode == nil)
    }

    // MARK: - Config

    private func config(entrypoint: [String]? = nil, cmd: [String]? = ["sleep", "300"], networkDisabled: Bool? = nil) -> ContainerConfig {
        ContainerConfig(
            Hostname: "web", Domainname: nil, User: nil, AttachStdin: false, AttachStdout: true, AttachStderr: true, ExposedPorts: nil, Tty: false,
            OpenStdin: false, StdinOnce: false, Env: ["PATH=/bin"], Cmd: cmd, Healthcheck: nil, ArgsEscaped: nil, Image: "alpine", Volumes: nil,
            WorkingDir: nil, Entrypoint: entrypoint, NetworkDisabled: networkDisabled, MacAddress: nil, OnBuild: nil, Labels: nil, StopSignal: nil,
            StopTimeout: nil, Shell: nil)
    }

    @Test func configAlwaysHasMobysKeys() throws {
        let encoded = try json(config())
        let always: Set<String> = [
            "Hostname", "Domainname", "User", "AttachStdin", "AttachStdout", "AttachStderr", "Tty", "OpenStdin", "StdinOnce", "Env", "Cmd", "Image",
            "Volumes", "WorkingDir", "Entrypoint", "Labels",
        ]
        #expect(Set(encoded.keys) == always)
        #expect(encoded["Entrypoint"] is NSNull, "no entrypoint is null, not a missing key")
        #expect(encoded["Volumes"] is NSNull)
        #expect(encoded["Domainname"] as? String == "")
        #expect((encoded["Labels"] as? [String: Any])?.isEmpty == true)
    }

    @Test func configLeavesOutWhatMobyOnlySendsWhenSet() throws {
        #expect(try json(config(networkDisabled: false))["NetworkDisabled"] == nil)
        #expect(try json(config(networkDisabled: true))["NetworkDisabled"] as? Bool == true)
        #expect(try json(config(entrypoint: ["/entry"]))["Entrypoint"] as? [String] == ["/entry"])
    }

    // MARK: - What the route derives

    @Test func withoutACreateRecordTheWholeCommandLineIsTheCmd() throws {
        let container = try makeContainerSnapshot(nativeId: "web", networks: [], labels: [:])
        let command = ContainerInspectRoute.requestedCommand(of: container)
        #expect(command.entrypoint == nil)
        #expect(command.cmd == [container.configuration.initProcess.executable] + container.configuration.initProcess.arguments)
        #expect(command.volumes == nil)
    }

    @Test func theCreateRecordGivesBackEntrypointCmdAndVolumes() throws {
        let record = CommitImageConfig.CreateRecord(
            Entrypoint: ["/entry"], Cmd: ["serve"], ExposedPorts: [], Volumes: ["/data"], ImageLabels: [:], ImageStopSignal: nil)
        let container = try makeContainerSnapshot(nativeId: "web", networks: [], labels: record.labels())
        let command = ContainerInspectRoute.requestedCommand(of: container)
        #expect(command.entrypoint == ["/entry"])
        #expect(command.cmd == ["serve"])
        #expect(command.volumes?.keys.sorted() == ["/data"])
    }

    @Test func bindsAreTheVolumeAndBindMounts() {
        let mounts = [
            Filesystem.volume(name: "data", format: "ext4", source: "/volumes/data/volume.img", destination: "/data", options: []),
            Filesystem.virtiofs(source: "/host/src", destination: "/src", options: ["ro"]),
            Filesystem.tmpfs(destination: "/scratch", options: []),
        ]
        #expect(ContainerInspectRoute.hostConfigBinds(mounts) == ["data:/data", "/host/src:/src:ro"])
        #expect(ContainerInspectRoute.hostConfigBinds([]) == nil)
    }

    @Test func networkSettingsHaveTheSandboxKeysAndNoEndpointsConfig() throws {
        let settings = try json(
            ContainerNetworkSettings(Bridge: nil, SandboxID: nil, Ports: nil, SandboxKey: nil, Networks: [:], EndpointsConfig: [:]))
        #expect(Set(settings.keys) == ["SandboxID", "SandboxKey", "Ports", "Networks"])
    }
}
