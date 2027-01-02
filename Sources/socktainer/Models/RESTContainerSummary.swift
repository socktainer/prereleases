import Vapor

struct ContainerState: Content {
    let Status: String
    let Running: Bool
    let Paused: Bool
    let Restarting: Bool
    let OOMKilled: Bool
    let Dead: Bool
    let Pid: Int
    let ExitCode: Int
    let Error: String
    let StartedAt: String
    let FinishedAt: String
    let Health: ContainerHealth?
}

struct RESTContainerSummary: Content {
    let Id: String
    let Names: [String]
    let Image: String
    let ImageID: String
    let ImageManifestDescriptor: ImageOCIDescriptor?
    let Command: String
    let Created: Int64
    let Ports: [ContainerPort]
    let SizeRw: Int64?
    let SizeRootFs: Int64?
    let Labels: [String: String]
    let State: String
    let Status: String
    let HostConfig: ContainerHostConfig
    let NetworkSettings: ContainerNetworkSummary
    let Mounts: [ContainerMountPoint]
    /// The health of the container (API 1.52), `none` without a healthcheck.
    let Health: ContainerHealthSummary?
}

/// moby's `ContainerHealthSummary`: the status and failing streak, without the probe log.
struct ContainerHealthSummary: Content {
    let Status: String
    let FailingStreak: Int
}

struct RESTContainerInspect: Content {
    let Id: String
    let Created: String?
    let Path: String
    let Args: [String]
    let State: ContainerState
    let Image: String
    let ResolvConfPath: String
    let HostnamePath: String
    let HostsPath: String
    let LogPath: String?
    let Name: String
    let RestartCount: Int
    let Driver: String
    let Platform: String
    let ImageManifestDescriptor: ImageOCIDescriptor?
    let MountLabel: String
    let ProcessLabel: String
    let AppArmorProfile: String
    let ExecIDs: [String]?
    let HostConfig: HostConfig
    /// None: Docker's containerd store has no graph driver either, and reports `Storage`.
    let GraphDriver: ContainerDriverData?
    /// Where the root filesystem comes from (API 1.52).
    var Storage: ContainerStorage? = nil
    let SizeRw: Int64?
    let SizeRootFs: Int64?
    let Mounts: [ContainerMountPoint]
    let Config: ContainerConfig
    let NetworkSettings: ContainerNetworkSettings
}

struct RESTContainerListQuery: Content {
    let all: Bool?
}

/// moby's `Storage` of an inspected container: the snapshot its root filesystem is.
struct ContainerStorage: Content {
    struct RootFSStorage: Content {
        struct Snapshot: Content {
            let Name: String
        }
        let Snapshot: Snapshot
    }
    let RootFS: RootFSStorage

    /// Apple Container gives a container an ext4 block device cloned from the image's.
    static let appleContainer = ContainerStorage(RootFS: .init(Snapshot: .init(Name: "ext4")))
}
