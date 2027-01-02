import Vapor

// TODO: Sort out this file into logical sections

struct EmptyObject: Content {
    // Empty struct to represent {} in JSON
}

struct HealthcheckConfig: Content {
    let Test: [String]?
    let Interval: Int?
    let Timeout: Int?
    let Retries: Int?
    let StartPeriod: Int?
    var StartInterval: Int? = nil

    /// Docker's create-time merge: an omitted request inherits the image's
    /// HEALTHCHECK, and unset (empty/zero) request fields fall back to it.
    static func merged(request: HealthcheckConfig?, image: HealthcheckConfig?) -> HealthcheckConfig? {
        guard let request else { return image }
        guard let image else { return request }
        func pick(_ value: Int?, _ fallback: Int?) -> Int? { (value ?? 0) != 0 ? value : fallback }
        return HealthcheckConfig(
            Test: request.Test?.isEmpty == false ? request.Test : image.Test,
            Interval: pick(request.Interval, image.Interval),
            Timeout: pick(request.Timeout, image.Timeout),
            Retries: pick(request.Retries, image.Retries),
            StartPeriod: pick(request.StartPeriod, image.StartPeriod),
            StartInterval: pick(request.StartInterval, image.StartInterval)
        )
    }
}

struct HealthLogEntry: Content {
    let Start: String
    let End: String
    let ExitCode: Int32
    let Output: String
}

struct ContainerHealth: Content {
    let Status: String
    let FailingStreak: Int
    let Log: [HealthLogEntry]
}

struct HostConfig: Content {
    let Binds: [String]?
    let BlkioWeight: Int?
    let BlkioWeightDevice: [BlkioWeightDevice]?
    let BlkioDeviceReadBps: [BlkioDeviceRate]?
    let BlkioDeviceWriteBps: [BlkioDeviceRate]?
    let BlkioDeviceReadIOps: [BlkioDeviceRate]?
    let BlkioDeviceWriteIOps: [BlkioDeviceRate]?
    let MemorySwappiness: Int?
    let NanoCpus: Int?
    let CapAdd: [String]?
    let CapDrop: [String]?
    let ContainerIDFile: String?
    let CpuPeriod: Int?
    let CpuRealtimePeriod: Int?
    let CpuRealtimeRuntime: Int?
    let CpuShares: Int?
    let CpuQuota: Int?
    let CpusetCpus: String?
    let CpusetMems: String?
    let Devices: [Device]?
    let DeviceCgroupRules: [String]?
    let DeviceRequests: [DeviceRequest]?
    let DiskQuota: Int?
    let Dns: [String]?
    let DnsOptions: [String]?
    let DnsSearch: [String]?
    let ExtraHosts: [String]?
    let GroupAdd: [String]?
    let IpcMode: String?
    let Cgroup: String?
    let Links: [String]?
    let LogConfig: LogConfig?
    let LxcConf: [String]?
    let Memory: Int?
    let MemorySwap: Int?
    let MemoryReservation: Int?
    let KernelMemory: Int?
    let NetworkMode: String?
    let OomKillDisable: Bool?
    let Init: Bool?
    let AutoRemove: Bool?
    let OomScoreAdj: Int?
    let PortBindings: [String: [PortBinding]]?
    let Privileged: Bool?
    let PublishAllPorts: Bool?
    let ReadonlyRootfs: Bool?
    let RestartPolicy: RestartPolicy?
    let Ulimits: [Ulimit]?
    let CpuCount: Int?
    let CpuPercent: Int?
    let IOMaximumIOps: Int?
    let IOMaximumBandwidth: Int?
    let VolumesFrom: [String]?
    let Mounts: [Mount]?
    let PidMode: String?
    let Isolation: String?
    let SecurityOpt: [String]?
    let MaskedPaths: [String]?
    let ReadonlyPaths: [String]?
    let StorageOpt: [String]?
    let CgroupParent: String?
    let VolumeDriver: String?
    let ShmSize: Int?
    let PidsLimit: Int?
    let Runtime: String?
    let Tmpfs: [String: String]?
    let UTSMode: String?
    let UsernsMode: String?
    let Sysctls: [String: String]?
    let ConsoleSize: [Int]?
    let CgroupnsMode: String?
    /// Arbitrary key/value metadata set at create, which is not a label (API 1.43).
    let Annotations: [String: String]?

    public init(
        networkMode: String? = nil,
        restartPolicy: RestartPolicy? = nil,
        portBindings: [String: [PortBinding]]? = nil,
        autoRemove: Bool? = nil,
        ulimits: [Ulimit]? = nil,
        memory: Int? = nil,
        nanoCpus: Int? = nil,
        annotations: [String: String]? = nil,
        binds: [String]? = nil,
        oomKillDisable: Bool? = nil,
        readonlyRootfs: Bool? = nil,
        maskedPaths: [String]? = nil,
        readonlyPaths: [String]? = nil
    ) {
        self.Binds = binds
        self.BlkioWeight = nil
        self.BlkioWeightDevice = nil
        self.BlkioDeviceReadBps = nil
        self.BlkioDeviceWriteBps = nil
        self.BlkioDeviceReadIOps = nil
        self.BlkioDeviceWriteIOps = nil
        self.MemorySwappiness = nil
        self.NanoCpus = nanoCpus
        self.CapAdd = nil
        self.CapDrop = nil
        self.ContainerIDFile = nil
        self.CpuPeriod = nil
        self.CpuRealtimePeriod = nil
        self.CpuRealtimeRuntime = nil
        self.CpuShares = nil
        self.CpuQuota = nil
        self.CpusetCpus = nil
        self.CpusetMems = nil
        self.Devices = nil
        self.DeviceCgroupRules = nil
        self.DeviceRequests = nil
        self.DiskQuota = nil
        self.Dns = nil
        self.DnsOptions = nil
        self.DnsSearch = nil
        self.ExtraHosts = nil
        self.GroupAdd = nil
        self.IpcMode = nil
        self.Cgroup = nil
        self.Links = nil
        self.LogConfig = nil
        self.LxcConf = nil
        self.Memory = memory
        self.MemorySwap = nil
        self.MemoryReservation = nil
        self.KernelMemory = nil
        self.NetworkMode = networkMode
        self.OomKillDisable = oomKillDisable
        self.Init = nil
        self.AutoRemove = autoRemove
        self.OomScoreAdj = nil
        self.PortBindings = portBindings
        self.Privileged = nil
        self.PublishAllPorts = nil
        self.ReadonlyRootfs = readonlyRootfs
        self.RestartPolicy = restartPolicy
        self.Ulimits = ulimits
        self.CpuCount = nil
        self.CpuPercent = nil
        self.IOMaximumIOps = nil
        self.IOMaximumBandwidth = nil
        self.VolumesFrom = nil
        self.Mounts = nil
        self.PidMode = nil
        self.Isolation = nil
        self.SecurityOpt = nil
        self.MaskedPaths = maskedPaths
        self.ReadonlyPaths = readonlyPaths
        self.StorageOpt = nil
        self.CgroupParent = nil
        self.VolumeDriver = nil
        self.ShmSize = nil
        self.PidsLimit = nil
        self.Runtime = nil
        self.Tmpfs = nil
        self.UTSMode = nil
        self.UsernsMode = nil
        self.Sysctls = nil
        self.ConsoleSize = nil
        self.CgroupnsMode = nil
        self.Annotations = annotations
    }

    /// moby's `HostConfig` as an inspect sends it: every key, always, with the zero value
    /// (`null`, `""`, `0`, `false`) for what is not set or does not exist here. A client then
    /// finds each key it reads, as `docker inspect -f '{{.HostConfig.…}}'` requires.
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(Binds, forKey: .Binds)
        try c.encode(ContainerIDFile ?? "", forKey: .ContainerIDFile)
        try c.encode(LogConfig ?? socktainer.LogConfig(Type: "local", Config: [:]), forKey: .LogConfig)
        try c.encode(NetworkMode ?? "default", forKey: .NetworkMode)
        try c.encode(PortBindings ?? [:], forKey: .PortBindings)
        let policy = RestartPolicy ?? socktainer.RestartPolicy(Name: "no", MaximumRetryCount: nil)
        try c.encode(socktainer.RestartPolicy(Name: policy.Name, MaximumRetryCount: policy.MaximumRetryCount ?? 0), forKey: .RestartPolicy)
        try c.encode(AutoRemove ?? false, forKey: .AutoRemove)
        try c.encode(VolumeDriver ?? "", forKey: .VolumeDriver)
        try c.encode(VolumesFrom, forKey: .VolumesFrom)
        try c.encode(ConsoleSize ?? [0, 0], forKey: .ConsoleSize)
        try c.encodeIfPresent(Annotations, forKey: .Annotations)
        try c.encode(CapAdd, forKey: .CapAdd)
        try c.encode(CapDrop, forKey: .CapDrop)
        // Each container is a VM of its own: nothing is shared with a host namespace.
        try c.encode(CgroupnsMode ?? "private", forKey: .CgroupnsMode)
        try c.encode(Dns, forKey: .Dns)
        try c.encode(DnsOptions, forKey: .DnsOptions)
        try c.encode(DnsSearch, forKey: .DnsSearch)
        try c.encode(ExtraHosts, forKey: .ExtraHosts)
        try c.encode(GroupAdd, forKey: .GroupAdd)
        try c.encode(IpcMode ?? "private", forKey: .IpcMode)
        try c.encode(Cgroup ?? "", forKey: .Cgroup)
        try c.encode(Links, forKey: .Links)
        try c.encode(OomScoreAdj ?? 0, forKey: .OomScoreAdj)
        try c.encode(PidMode ?? "", forKey: .PidMode)
        try c.encode(Privileged ?? false, forKey: .Privileged)
        try c.encode(PublishAllPorts ?? false, forKey: .PublishAllPorts)
        try c.encode(ReadonlyRootfs ?? false, forKey: .ReadonlyRootfs)
        try c.encode(SecurityOpt, forKey: .SecurityOpt)
        try c.encode(UTSMode ?? "", forKey: .UTSMode)
        try c.encode(UsernsMode ?? "", forKey: .UsernsMode)
        try c.encode(ShmSize ?? 0, forKey: .ShmSize)
        try c.encode(Runtime ?? "", forKey: .Runtime)
        try c.encode(Isolation ?? "", forKey: .Isolation)
        try c.encode(CpuShares ?? 0, forKey: .CpuShares)
        try c.encode(Memory ?? 0, forKey: .Memory)
        try c.encode(NanoCpus ?? 0, forKey: .NanoCpus)
        try c.encode(CgroupParent ?? "", forKey: .CgroupParent)
        try c.encode(BlkioWeight ?? 0, forKey: .BlkioWeight)
        try c.encode(BlkioWeightDevice, forKey: .BlkioWeightDevice)
        try c.encode(BlkioDeviceReadBps, forKey: .BlkioDeviceReadBps)
        try c.encode(BlkioDeviceWriteBps, forKey: .BlkioDeviceWriteBps)
        try c.encode(BlkioDeviceReadIOps, forKey: .BlkioDeviceReadIOps)
        try c.encode(BlkioDeviceWriteIOps, forKey: .BlkioDeviceWriteIOps)
        try c.encode(CpuPeriod ?? 0, forKey: .CpuPeriod)
        try c.encode(CpuQuota ?? 0, forKey: .CpuQuota)
        try c.encode(CpuRealtimePeriod ?? 0, forKey: .CpuRealtimePeriod)
        try c.encode(CpuRealtimeRuntime ?? 0, forKey: .CpuRealtimeRuntime)
        try c.encode(CpusetCpus ?? "", forKey: .CpusetCpus)
        try c.encode(CpusetMems ?? "", forKey: .CpusetMems)
        try c.encode(Devices, forKey: .Devices)
        try c.encode(DeviceCgroupRules, forKey: .DeviceCgroupRules)
        try c.encode(DeviceRequests, forKey: .DeviceRequests)
        try c.encode(MemoryReservation ?? 0, forKey: .MemoryReservation)
        try c.encode(MemorySwap ?? 0, forKey: .MemorySwap)
        try c.encode(MemorySwappiness, forKey: .MemorySwappiness)
        try c.encode(OomKillDisable, forKey: .OomKillDisable)  // false until started, then null: see the inspect route
        try c.encode(PidsLimit, forKey: .PidsLimit)
        try c.encode(Ulimits, forKey: .Ulimits)
        try c.encode(CpuCount ?? 0, forKey: .CpuCount)
        try c.encode(CpuPercent ?? 0, forKey: .CpuPercent)
        try c.encode(IOMaximumIOps ?? 0, forKey: .IOMaximumIOps)
        try c.encode(IOMaximumBandwidth ?? 0, forKey: .IOMaximumBandwidth)
        try c.encode(MaskedPaths, forKey: .MaskedPaths)
        try c.encode(ReadonlyPaths, forKey: .ReadonlyPaths)
        // Sent only when the request set them, as moby does.
        try c.encodeIfPresent(Mounts, forKey: .Mounts)
        try c.encodeIfPresent(Tmpfs, forKey: .Tmpfs)
        try c.encodeIfPresent(Sysctls, forKey: .Sysctls)
        try c.encodeIfPresent(StorageOpt, forKey: .StorageOpt)
        try c.encodeIfPresent(Init, forKey: .Init)
    }
}

struct BlkioWeightDevice: Content {
    let Path: String
    let Weight: Int
}

struct BlkioDeviceRate: Content {
    let Path: String
    let Rate: Int
}

struct Device: Content {
    let PathOnHost: String
    let PathInContainer: String
    let CgroupPermissions: String
}

struct DeviceRequest: Content {
    let Driver: String?
    let Count: Int?
    let DeviceIDs: [String]?
    let Capabilities: [[String]]?
    let Options: [String: String]?
}

struct LogConfig: Content {
    let `Type`: String
    let Config: [String: String]?
}

struct PortBinding: Content {
    let HostIp: String?
    let HostPort: String?
}

struct RestartPolicy: Content {
    let Name: String
    let MaximumRetryCount: Int?
}

struct Ulimit: Content {
    let Name: String
    let Soft: Int
    let Hard: Int
}

struct Mount: Content {
    let Target: String
    let Source: String
    let MountType: String
    let ReadOnly: Bool?
    let Consistency: String?
    let BindOptions: BindOptions?
    let VolumeOptions: VolumeOptions?
    let TmpfsOptions: TmpfsOptions?

    enum CodingKeys: String, CodingKey {
        case Target
        case Source
        case MountType = "Type"
        case ReadOnly
        case Consistency
        case BindOptions
        case VolumeOptions
        case TmpfsOptions
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        Target = try c.decode(String.self, forKey: .Target)
        // Docker omits Source for anonymous volumes (e.g. compose `- /data`).
        Source = try c.decodeIfPresent(String.self, forKey: .Source) ?? ""
        MountType = try c.decode(String.self, forKey: .MountType)
        ReadOnly = try c.decodeIfPresent(Bool.self, forKey: .ReadOnly)
        Consistency = try c.decodeIfPresent(String.self, forKey: .Consistency)
        BindOptions = try c.decodeIfPresent(socktainer.BindOptions.self, forKey: .BindOptions)
        VolumeOptions = try c.decodeIfPresent(socktainer.VolumeOptions.self, forKey: .VolumeOptions)
        TmpfsOptions = try c.decodeIfPresent(socktainer.TmpfsOptions.self, forKey: .TmpfsOptions)
    }
}

struct BindOptions: Content {
    let Propagation: String?
}

struct VolumeOptions: Content {
    let NoCopy: Bool?
    let Labels: [String: String]?
    let DriverConfig: VolumeDriverConfig?
}

struct VolumeDriverConfig: Content {
    let Name: String?
    let Options: [String: String]?
}

struct TmpfsOptions: Content {
    let SizeBytes: Int?
    let Mode: Int?
}

struct ContainerNetworkSettings: Content {
    let Bridge: String?
    let SandboxID: String?
    let Ports: [String: [PortBinding]]?
    let SandboxKey: String?
    let Networks: [String: ContainerEndpointSettings]?
    /// Not a key of moby's `NetworkSettings` (it belongs to a create request's
    /// `NetworkingConfig`): kept for callers, not encoded.
    let EndpointsConfig: [String: ContainerEndpointSettings]?

    /// moby's keys: the sandbox ones are always there, empty without a network sandbox.
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(Bridge, forKey: .Bridge)
        try container.encode(SandboxID ?? "", forKey: .SandboxID)
        try container.encode(SandboxKey ?? "", forKey: .SandboxKey)
        try container.encode(Ports ?? [:], forKey: .Ports)
        try container.encode(Networks ?? [:], forKey: .Networks)
    }
}

/// Address type for SecondaryIPAddresses and SecondaryIPv6Addresses
struct Address: Content {
    let Addr: String?
    let PrefixLen: Int?
}

struct ContainerEndpointSettings: Content {
    let IPAMConfig: ContainerIPAMConfig?
    let Links: [String]?
    let Aliases: [String]?
    let NetworkID: String?
    let EndpointID: String?
    let Gateway: String?
    let IPAddress: String?
    let IPPrefixLen: Int?
    let IPv6Gateway: String?
    let GlobalIPv6Address: String?
    let GlobalIPv6PrefixLen: Int?
    let MacAddress: String?
    let DriverOpts: [String: String]?

    /// The keys moby's `EndpointSettings` has besides the ones stored here.
    private enum MobyKeys: String, CodingKey {
        case DNSNames, GwPriority
    }

    /// Every key, always, as moby encodes an endpoint: what is unknown is null, an empty
    /// string or zero rather than absent, so a client finds the keys it reads.
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(IPAMConfig, forKey: .IPAMConfig)
        try container.encode(Links, forKey: .Links)
        try container.encode(Aliases, forKey: .Aliases)
        try container.encode(NetworkID ?? "", forKey: .NetworkID)
        try container.encode(EndpointID ?? "", forKey: .EndpointID)
        try container.encode(Gateway ?? "", forKey: .Gateway)
        try container.encode(IPAddress ?? "", forKey: .IPAddress)
        try container.encode(IPPrefixLen ?? 0, forKey: .IPPrefixLen)
        try container.encode(IPv6Gateway ?? "", forKey: .IPv6Gateway)
        try container.encode(GlobalIPv6Address ?? "", forKey: .GlobalIPv6Address)
        try container.encode(GlobalIPv6PrefixLen ?? 0, forKey: .GlobalIPv6PrefixLen)
        try container.encode(MacAddress ?? "", forKey: .MacAddress)
        try container.encode(DriverOpts, forKey: .DriverOpts)
        var moby = encoder.container(keyedBy: MobyKeys.self)
        // The names the container answers to on the network are its aliases here.
        try moby.encode(Aliases, forKey: .DNSNames)
        try moby.encode(0, forKey: .GwPriority)
    }
}

struct ContainerIPAMConfig: Content {
    let IPv4Address: String?
    let IPv6Address: String?
    let LinkLocalIPs: [String]?
}

struct ContainerConfig: Content {
    let Hostname: String?
    let Domainname: String?
    let User: String?
    let AttachStdin: Bool?
    let AttachStdout: Bool?
    let AttachStderr: Bool?
    let ExposedPorts: [String: EmptyObject]?
    let Tty: Bool?
    let OpenStdin: Bool?
    let StdinOnce: Bool?
    let Env: [String]?
    let Cmd: [String]?
    let Healthcheck: HealthcheckConfig?
    let ArgsEscaped: Bool?
    let Image: String
    let Volumes: [String: EmptyObject]?
    let WorkingDir: String?
    let Entrypoint: [String]?
    let NetworkDisabled: Bool?
    let MacAddress: String?
    let OnBuild: [String]?
    let Labels: [String: String]?
    let StopSignal: String?
    let StopTimeout: Int?
    let Shell: [String]?

    /// moby's container `Config`: the keys it always sends are there (null or empty when
    /// unset), and the ones it only sends when set are left out otherwise.
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(Hostname ?? "", forKey: .Hostname)
        try c.encode(Domainname ?? "", forKey: .Domainname)
        try c.encode(User ?? "", forKey: .User)
        try c.encode(AttachStdin ?? false, forKey: .AttachStdin)
        try c.encode(AttachStdout ?? false, forKey: .AttachStdout)
        try c.encode(AttachStderr ?? false, forKey: .AttachStderr)
        try c.encodeIfPresent(ExposedPorts, forKey: .ExposedPorts)
        try c.encode(Tty ?? false, forKey: .Tty)
        try c.encode(OpenStdin ?? false, forKey: .OpenStdin)
        try c.encode(StdinOnce ?? false, forKey: .StdinOnce)
        try c.encode(Env, forKey: .Env)
        try c.encode(Cmd, forKey: .Cmd)
        try c.encodeIfPresent(Healthcheck, forKey: .Healthcheck)
        try c.encodeIfPresent(ArgsEscaped == true ? true : nil, forKey: .ArgsEscaped)
        try c.encode(Image, forKey: .Image)
        try c.encode(Volumes, forKey: .Volumes)
        try c.encode(WorkingDir ?? "", forKey: .WorkingDir)
        try c.encode(Entrypoint, forKey: .Entrypoint)
        try c.encodeIfPresent(NetworkDisabled == true ? true : nil, forKey: .NetworkDisabled)
        try c.encodeIfPresent(MacAddress, forKey: .MacAddress)
        try c.encodeIfPresent(OnBuild, forKey: .OnBuild)
        try c.encode(Labels ?? [:], forKey: .Labels)
        try c.encodeIfPresent(StopSignal, forKey: .StopSignal)
        try c.encodeIfPresent(StopTimeout, forKey: .StopTimeout)
        try c.encodeIfPresent(Shell, forKey: .Shell)
    }
}

// `/networks` related
public struct NetworkConfigReference: Codable, Sendable {
    public let Network: String
}

public struct NetworkContainer: Codable, Sendable {
    public let Name: String
    public let EndpointID: String?
    public let MacAddress: String?
    public let IPv4Address: String
    public let IPv6Address: String?
}

public struct NetworkLabel: Codable {
    public let Name: String
}

public struct NetworkIPAMConfig: Codable, Sendable {
    public let Subnet: String?
    public let IPRange: String?
    public let Gateway: String?
    public let AuxiliaryAddresses: [String: String]?
}

public struct NetworkIPAM: Codable, Sendable {
    public let Driver: String
    public let Config: [NetworkIPAMConfig]
    /// Driver options; none are supported, and moby sends the key as null then.
    public let Options: [String: String]?

    public init(Driver: String, Config: [NetworkIPAMConfig], Options: [String: String]? = nil) {
        self.Driver = Driver
        self.Config = Config
        self.Options = Options
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(Driver, forKey: .Driver)
        try container.encode(Config, forKey: .Config)
        try container.encode(Options, forKey: .Options)
    }
}

// `/volumes` related

struct VolumeRequest: Content {
    let Name: String?
    let Driver: String?
    let DriverOpts: [String: String]?
    let Labels: [String: String]?
    let ClusterVolumeSpec: EmptyObject?
}

struct VolumeUsageData: Content {
    let Size: Int64
    let RefCount: Int64
    init(Size: Int64, RefCount: Int64) {
        self.Size = Size
        self.RefCount = RefCount
    }
    init() {
        self.Size = -1  // will return -1, we have no option to calculate the actual usage of volume
        self.RefCount = -1  // will return -1, we don't map attached containers to volumes
    }
}

struct Volume: Content {
    let Name: String
    let Driver: String
    let Mountpoint: String
    let CreatedAt: String?
    let Status: [String: String]?
    let Labels: [String: String]?
    let Scope: String
    let ClusterVolume: EmptyObject?  // unused, only part of swarm
    let Options: [String: String]
    let UsageData: VolumeUsageData?
}

struct VolumeInfo: Content {
    let CreatedAt: String
    let Driver: String
    let Labels: [String: String]?
    let Mountpoint: String
    let Name: String
    let Options: [String: String]
    let Scope: String
    let Status: [String: String]?  // we do not report any status from the underlying driver at the moment
    let UsageData: VolumeUsageData?
}

// image related

struct ImageOCIDescriptor: Content {
    let mediaType: String
    let digest: String
    let size: Int64
    let urls: [String]?
    let annotations: [String: String]?
    let platform: ImageOCIPlatform?
}

struct ImageOCIPlatform: Content {
    let architecture: String
    let os: String
    let osVersion: String?
    let osFeatures: [String]?
    let variant: String?
}

// container related

struct ContainerDriverData: Content {
    let Name: String
    let Data: [String: String]
}

struct ContainerMountPoint: Content {
    let type: String
    let name: String?
    let source: String
    let destination: String
    let driver: String?
    let mode: String
    let rw: Bool
    let propagation: String

    enum CodingKeys: String, CodingKey {
        case type = "Type"
        case name = "Name"
        case source = "Source"
        case destination = "Destination"
        case driver = "Driver"
        case mode = "Mode"
        case rw = "RW"
        case propagation = "Propagation"
    }
}

struct ContainerPort: Content {
    let IP: String?
    let PrivatePort: Int
    let PublicPort: Int?
    let type: String

    enum CodingKeys: String, CodingKey {
        case IP
        case PrivatePort
        case PublicPort
        case type = "Type"
    }
}

struct ContainerHostConfig: Content {
    let NetworkMode: String
    let Annotations: [String: String]?
}

struct ContainerNetworkSummary: Content {
    let Networks: [String: ContainerEndpointSettings]?
}

public struct ContainerWaitExitError: Codable, Sendable {
    public let Message: String?
}

// auth related

struct AuthConfig: Content {
    let username: String?
    let password: String?
    let email: String?
    let serveraddress: String?
}
