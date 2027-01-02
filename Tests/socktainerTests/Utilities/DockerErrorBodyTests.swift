import Foundation
import Testing
import Vapor
import VaporTesting

@testable import socktainer

/// An error reply is moby's `{"message": …}` and nothing else: Vapor's `error` and `reason`
/// fields beside it made every error differ in shape from dockerd's.
struct DockerErrorBodyTests {
    private func withErrors(_ test: @escaping (Application) async throws -> Void) async throws {
        try await withApp(configure: { _ in }) { app in
            app.middleware.use(DockerErrorMiddleware(), at: .beginning)
            app.get("abort") { _ -> String in throw Abort(.conflict, reason: "already in use") }
            app.get("other") { _ -> String in throw NSError(domain: "boom", code: 1) }
            app.get("text") { _ in Response(status: .notFound, body: .init(string: "container x not found")) }
            app.get("empty") { _ in Response(status: .badRequest) }
            app.get("docker") { _ -> Response in
                let response = Response(status: .internalServerError, body: .init(string: #"{"message":"as is","detail":1}"#))
                response.headers.replaceOrAdd(name: .contentType, value: "application/json")
                return response
            }
            app.get("vapor") { _ -> Response in
                let response = Response(status: .forbidden, body: .init(string: #"{"error":true,"reason":"nope"}"#))
                response.headers.replaceOrAdd(name: .contentType, value: "application/json")
                return response
            }
            try await test(app)
        }
    }

    private func body(_ res: TestingHTTPResponse) -> [String: Any] {
        (try? JSONSerialization.jsonObject(with: Data(buffer: res.body))) as? [String: Any] ?? [:]
    }

    @Test(arguments: [("abort", 409, "already in use"), ("text", 404, "container x not found"), ("empty", 400, "error"), ("vapor", 403, "nope")])
    func anErrorIsTheMessageAlone(path: String, status: Int, message: String) async throws {
        try await withErrors { app in
            try await app.testing().test(.GET, "/\(path)") { res async in
                #expect(res.status.code == status)
                let json = body(res)
                #expect(json["message"] as? String == message)
                #expect(Set(json.keys) == ["message"], "no error or reason field beside the message")
            }
        }
    }

    @Test func anUnexpectedFailureIsAServerErrorWithAMessage() async throws {
        try await withErrors { app in
            try await app.testing().test(.GET, "/other") { res async in
                #expect(res.status == .internalServerError)
                #expect(Set(body(res).keys) == ["message"])
            }
        }
    }

    @Test func aBodyThatAlreadyHasAMessageIsLeftAsItIs() async throws {
        try await withErrors { app in
            try await app.testing().test(.GET, "/docker") { res async in
                let json = body(res)
                #expect(json["message"] as? String == "as is")
                #expect(json["detail"] as? Int == 1)
            }
        }
    }
}
