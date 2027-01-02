import ContainerAPIClient

/// The disk usage of a container, for the `SizeRw` and `SizeRootFs` of `size=true`.
enum ContainerDiskSize {
    /// Nil when Apple Container cannot tell (the container is gone, or the call fails): a list
    /// or an inspect must not fail for a size.
    static func of(_ id: String) async -> Int64? {
        guard let bytes = try? await ContainerClient().diskUsage(id: id) else { return nil }
        return Int64(clamping: bytes)
    }
}
