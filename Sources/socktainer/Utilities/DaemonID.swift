import Foundation

/// The `ID` of `GET /info`: "unique identifier of the daemon", which Docker keeps for the life
/// of an installation. Created on first use and kept in the state directory, so an instance
/// keeps its id across restarts and two instances with their own state directories differ.
enum DaemonID {
    static let fileName = "daemon-id"

    /// The id stored in `directory`, created there if there is none yet. When the directory
    /// cannot be written, the id still holds for the life of the process.
    static func load(in directory: URL) -> String {
        let file = directory.appendingPathComponent(fileName)
        if let stored = try? String(contentsOf: file, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines),
            UUID(uuidString: stored) != nil
        {
            return stored
        }
        let id = fallback
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? Data(id.utf8).write(to: file, options: .atomic)
        return id
    }

    private static let fallback = UUID().uuidString.lowercased()
}
