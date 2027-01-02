import Foundation
import Logging
import Testing
import Vapor

@testable import socktainer

/// `POST /build?remote=<URL>` fetches its context from the URL (issue #631).
struct RemoteBuildContextTests {
    @Test func aDockerfileIsNotAnArchive() {
        #expect(RemoteBuildContext.kind(of: Data("FROM alpine\nRUN true\n".utf8)) == .dockerfile)
        #expect(RemoteBuildContext.kind(of: Data()) == .dockerfile)
        // Long enough to reach the tar magic's offset, without it.
        #expect(RemoteBuildContext.kind(of: Data(repeating: 0x23, count: 600)) == .dockerfile)
    }

    @Test func aTarIsRecognisedByItsHeader() {
        var header = Data(repeating: 0, count: 512)
        header.replaceSubrange(257..<262, with: Data("ustar".utf8))
        #expect(RemoteBuildContext.kind(of: header) == .archive)
    }

    @Test(arguments: [[0x1f, 0x8b, 0x08], [0x42, 0x5a, 0x68, 0x39], [0xfd, 0x37, 0x7a, 0x58, 0x5a, 0x00], [0x28, 0xb5, 0x2f, 0xfd]] as [[UInt8]])
    func aCompressedArchiveIsRecognisedByItsMagic(magic: [UInt8]) {
        #expect(RemoteBuildContext.kind(of: Data(magic + [0, 0, 0, 0])) == .archive)
    }

    @Test(arguments: ["git://github.com/org/repo", "https://github.com/org/repo.git", "file:///etc/passwd", "ftp://host/ctx.tar", "not a url", "https://"])
    func onlyAnHttpUrlOfAFileIsFetched(remote: String) async {
        do {
            _ = try await BuildRoute.fetchRemoteContext(remote, logger: Logger(label: "test"))
            Issue.record("expected \(remote) to be refused")
        } catch let abort as Abort {
            #expect(abort.status == .badRequest)
        } catch {
            Issue.record("expected an Abort, got \(error)")
        }
    }
}
