import Foundation

/// Which images were pulled through this daemon, and from which repositories: the `Identity.Pull`
/// of an image inspect (API 1.53). The image store does not record where an image came from, so
/// it is noted at pull time and kept in the state directory. An image pulled before this
/// existed, or outside socktainer (`container image pull`), has no identity to report.
actor PulledImages {
    static let shared = PulledImages()
    static let fileName = "pulled-images.json"

    private var repositoriesByDigest: [String: [String]] = [:]
    private var file: URL?

    /// Loads what earlier runs recorded, and keeps recording in `storageDirectory`.
    func configure(storageDirectory: URL) {
        file = storageDirectory.appendingPathComponent(Self.fileName)
        if let file, let data = try? Data(contentsOf: file),
            let stored = try? JSONDecoder().decode([String: [String]].self, from: data)
        {
            repositoriesByDigest = stored
        }
    }

    /// Notes that the image with `digest` was pulled as `reference`.
    func record(digest: String, reference: String) {
        let repository = Self.repository(of: reference)
        guard !digest.isEmpty, !repository.isEmpty, repositoriesByDigest[digest]?.contains(repository) != true else { return }
        repositoriesByDigest[digest, default: []].append(repository)
        guard let file, let data = try? JSONEncoder().encode(repositoriesByDigest) else { return }
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: file, options: .atomic)
    }

    /// Nil for an image that was not pulled here.
    func identity(of digest: String) -> ImageIdentity? {
        guard let repositories = repositoriesByDigest[digest], !repositories.isEmpty else { return nil }
        return ImageIdentity(Pull: repositories.map { ImageIdentity.PullSource(Repository: $0) })
    }

    /// The repository of a reference: without its digest, and without its tag (what follows
    /// the last colon, unless that colon belongs to a registry port).
    static func repository(of reference: String) -> String {
        var name = reference
        if let at = name.firstIndex(of: "@") { name = String(name[..<at]) }
        if let colon = name.lastIndex(of: ":"), !name[colon...].contains("/") { name = String(name[..<colon]) }
        return name
    }
}
