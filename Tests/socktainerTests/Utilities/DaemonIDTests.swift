import Foundation
import Testing

@testable import socktainer

/// `GET /info` has an `ID` that identifies the installation and survives restarts (issue #618).
struct DaemonIDTests {
    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("daemon-id-\(UUID().uuidString)")
    }

    @Test func theIdIsCreatedOnceAndKept() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let first = DaemonID.load(in: directory)
        #expect(UUID(uuidString: first) != nil)
        #expect(DaemonID.load(in: directory) == first, "the same id on every call")
        let stored = try String(contentsOf: directory.appendingPathComponent(DaemonID.fileName), encoding: .utf8)
        #expect(stored == first, "kept in the state directory, so a restart finds it")
    }

    @Test func anIdAlreadyStoredIsUsed() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let existing = UUID().uuidString.lowercased()
        try Data("\(existing)\n".utf8).write(to: directory.appendingPathComponent(DaemonID.fileName))

        #expect(DaemonID.load(in: directory) == existing)
    }

    @Test func aCorruptFileIsReplaced() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not an id".utf8).write(to: directory.appendingPathComponent(DaemonID.fileName))

        let id = DaemonID.load(in: directory)
        #expect(UUID(uuidString: id) != nil)
        #expect(DaemonID.load(in: directory) == id)
    }

    @Test func anUnwritableDirectoryStillGivesAStableId() {
        let unwritable = URL(fileURLWithPath: "/dev/null/daemon-id-test")
        let id = DaemonID.load(in: unwritable)
        #expect(UUID(uuidString: id) != nil)
        #expect(DaemonID.load(in: unwritable) == id)
    }
}
