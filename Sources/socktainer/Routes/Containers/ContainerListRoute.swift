import ContainerAPIClient
import ContainerResource
import Vapor

struct ContainerListQuery: Content {
    var all: Bool?
    var limit: Int?
    var filters: String?
}

struct ContainerListRoute: RouteCollection {
    let client: ClientContainerProtocol

    func boot(routes: RoutesBuilder) throws {
        try routes.registerVersionedRoute(.GET, pattern: "/containers/json", use: ContainerListRoute.handler(client: client))
    }
}

extension ContainerListRoute {
    /// The descriptor of the image the container was created from, with the platform it runs
    /// as (`ImageManifestDescriptor`, API 1.48).
    /// `annotations`: those of the image's manifest for that platform, when they are known.
    static func imageManifestDescriptor(of container: ContainerSnapshot, annotations: [String: String]? = nil) -> ImageOCIDescriptor {
        let descriptor = container.configuration.image.descriptor
        let platform = container.configuration.platform
        return ImageOCIDescriptor(
            mediaType: descriptor.mediaType, digest: descriptor.digest, size: descriptor.size, urls: descriptor.urls,
            annotations: annotations ?? descriptor.annotations,
            platform: ImageOCIPlatform(
                architecture: platform.architecture, os: platform.os, osVersion: platform.osVersion, osFeatures: platform.osFeatures,
                variant: platform.variant))
    }

    /// The `exited=<code>` filter: the container's exit code is one of the codes asked for.
    static func exitCode(_ code: Int32, matches values: [String]) -> Bool {
        values.contains { Int32($0) == code }
    }

    static func handler(client: ClientContainerProtocol) -> @Sendable (Request) async throws -> [RESTContainerSummary] {
        { req in
            let query = try req.query.decode(ContainerListQuery.self)
            let limit = query.limit ?? 0
            // Docker Engine API: limit returns "this number of most recently
            // created containers, including non-running ones", so a positive
            // limit implies the all behavior.
            let showAll = (query.all ?? false) || limit > 0
            let wantsSize = MobyBool.queryValue(req.query["size"] as String?)

            let parsedFilters = try DockerContainerFilterUtility.parseContainerFilters(filtersParam: query.filters, logger: req.logger)
            let containers = try await client.list(showAll: showAll, filters: parsedFilters)

            // Apply health filter here using the real HealthCheckManager state.
            // ClientContainerService skips the health filter to avoid a stale heuristic.
            let healthFilter = parsedFilters["health"]
            let healthManager = req.application.storage[HealthCheckManagerKey.self]
            // Likewise `exited`: the client kept the containers that ran and stopped, and the
            // code each one exited with is compared here.
            let exitedFilter = parsedFilters["exited"]
            var filteredContainers: [ContainerSnapshot] = []
            for container in containers {
                if let exitedFilter, !exitedFilter.isEmpty {
                    let code = await ContainerExitCodeStore.shared.lastCode(id: container.id) ?? 0
                    guard ContainerListRoute.exitCode(code, matches: exitedFilter) else { continue }
                }
                if let healthFilter, !healthFilter.isEmpty {
                    // Containers with no healthcheck configured report "none"
                    let status =
                        await healthManager?.currentHealth(for: container.id)?.Status ?? "none"
                    guard healthFilter.contains(status) else { continue }
                }
                filteredContainers.append(container)
            }

            // moby returns list responses newest-first regardless of limit.
            // Creation dates are resolved once per container here (the resolver
            // touches the filesystem) and reused for the summary's Created field.
            var decorated = filteredContainers.map {
                (container: $0, created: AppleContainerTimestampResolver.containerCreationDate($0))
            }
            decorated.sort { ($0.created ?? .distantPast) > ($1.created ?? .distantPast) }
            // A positive limit keeps only the N most recently created containers.
            if limit > 0 {
                decorated = Array(decorated.prefix(limit))
            }

            var summaries: [RESTContainerSummary] = []
            for (container, createdDate) in decorated {
                // Only with `size=true`: it is a call to Apple Container per container.
                let size = wantsSize ? await ContainerDiskSize.of(container.id) : nil
                let ports = container.configuration.publishedPorts.map { port in
                    ContainerPort(
                        IP: port.hostAddress.description,
                        PrivatePort: Int(port.containerPort),
                        PublicPort: Int(port.hostPort),
                        type: port.proto.rawValue
                    )
                }

                let networkMode = container.networkMode

                // As inspect reports them: the live attachments, or for a container that is not
                // running the networks it is configured for.
                let networkSettings = ContainerInspectRoute.networkEndpoints(for: container, dnsDomain: req.application.dnsDomain)
                let health = await healthManager?.currentHealth(for: container.id)

                let mounts = DockerEnvFile.reported(container.configuration.mounts).map { mount in
                    let mountType: String
                    let mountName: String?
                    let driver: String?

                    switch mount.type {
                    case .block(_, _, _):
                        mountType = "bind"
                        mountName = nil
                        driver = nil
                    case .volume(let name, _, _, _):
                        mountType = "volume"
                        mountName = name
                        driver = "local"
                    case .virtiofs:
                        mountType = "bind"
                        mountName = nil
                        driver = nil
                    case .tmpfs:
                        mountType = "tmpfs"
                        mountName = nil
                        driver = nil
                    }

                    let isReadOnly = mount.options.readonly
                    let mode = isReadOnly ? "ro" : "rw"

                    return ContainerMountPoint(
                        type: mountType,
                        name: mountName,
                        source: mount.source,
                        destination: mount.destination,
                        driver: driver,
                        mode: mode,
                        rw: !isReadOnly,
                        propagation: ""
                    )
                }

                let createdTimestamp = AppleContainerTimestampResolver.unixTimestampSeconds(createdDate)

                let mobyState = container.mobyState
                // Build human-readable status matching Docker's "Up X seconds/minutes/hours" format
                let baseStatus: String
                switch container.status {
                case .running:
                    if let started = container.startedDate {
                        baseStatus = "Up \(Self.humanReadableAge(since: started))"
                    } else {
                        baseStatus = "Up"
                    }
                case .stopped:
                    baseStatus = mobyState == "created" ? "Created" : "Exited"
                default:
                    baseStatus = mobyState
                }
                let statusStr: String
                if let health = await req.application.storage[HealthCheckManagerKey.self]?.currentHealth(
                    for: container.id)
                {
                    // Match Docker's format: "Up 2 minutes (healthy)" not "(health: healthy)"
                    statusStr = "\(baseStatus) (\(health.Status))"
                } else {
                    statusStr = baseStatus
                }

                let summary = RESTContainerSummary(
                    Id: DockerContainerID.hexId(for: container),
                    Names: ["/" + container.id],
                    Image: container.configuration.image.reference,
                    ImageID: container.configuration.image.digest,
                    ImageManifestDescriptor: ContainerListRoute.imageManifestDescriptor(
                        of: container, annotations: await ImageManifestAnnotations.shared.annotations(of: container)),
                    Command: ([container.configuration.initProcess.executable] + container.configuration.initProcess.arguments).joined(separator: " "),
                    Created: createdTimestamp,
                    Ports: ports,
                    // Both are the container's disk usage, the one figure Apple Container has (as in /system/df).
                    SizeRw: size,
                    SizeRootFs: size,
                    Labels: LabelNormalization.restore(container.configuration.labels),
                    State: mobyState,
                    Status: statusStr,
                    HostConfig: ContainerHostConfig(
                        NetworkMode: networkMode, Annotations: ContainerCreateRoute.annotations(from: container.configuration.labels)),
                    NetworkSettings: ContainerNetworkSummary(Networks: networkSettings.isEmpty ? nil : networkSettings),
                    Mounts: mounts,
                    Health: ContainerHealthSummary(Status: health?.Status ?? "none", FailingStreak: health?.FailingStreak ?? 0)
                )
                summaries.append(summary)
            }
            return summaries
        }
    }

    /// Returns a human-readable duration string matching Docker's "Up X seconds/minutes/hours/days" format.
    static func humanReadableAge(since date: Date) -> String {
        let seconds = max(0, Int(-date.timeIntervalSinceNow))
        if seconds < 60 { return "\(seconds) second\(seconds == 1 ? "" : "s")" }
        let minutes = seconds / 60
        if minutes < 60 { return "\(minutes) minute\(minutes == 1 ? "" : "s")" }
        let hours = minutes / 60
        if hours < 24 { return "\(hours) hour\(hours == 1 ? "" : "s")" }
        let days = hours / 24
        return "\(days) day\(days == 1 ? "" : "s")"
    }
}
