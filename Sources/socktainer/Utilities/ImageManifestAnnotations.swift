import ContainerAPIClient
import ContainerResource
import ContainerizationOCI

/// The annotations of an image's manifest for a platform, which Docker reports in a
/// container's `ImageManifestDescriptor`. A container only records the descriptor of the
/// image's index, so they are read from the index, once per image and platform.
actor ImageManifestAnnotations {
    static let shared = ImageManifestAnnotations()

    private var known: [String: [String: String]?] = [:]

    /// Nil when the image has none, or is gone from the store.
    func annotations(of container: ContainerSnapshot) async -> [String: String]? {
        let image = container.configuration.image
        let platform = container.configuration.platform
        let key = "\(image.digest)|\(platform.os)/\(platform.architecture)"
        if let cached = known[key] { return cached }
        let found = await Self.read(reference: image.reference, digest: image.digest, platform: platform)
        known[key] = .some(found)
        return found
    }

    private static func read(reference: String, digest: String, platform: Platform) async -> [String: String]? {
        guard let images = try? await ClientImage.list(),
            let image = images.first(where: { $0.digest == digest && $0.reference == reference }) ?? images.first(where: { $0.digest == digest }),
            let index = try? await image.index()
        else { return nil }
        return manifest(for: platform, in: index.manifests)?.annotations
    }

    /// The manifest of `manifests` built for `platform`.
    static func manifest(for platform: Platform, in manifests: [Descriptor]) -> Descriptor? {
        manifests.first { $0.platform?.os == platform.os && $0.platform?.architecture == platform.architecture }
    }
}
