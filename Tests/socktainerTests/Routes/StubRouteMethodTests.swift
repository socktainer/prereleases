import Testing
import Vapor
import VaporTesting

@testable import socktainer

/// The unsupported `/session` and `/plugins/{name}` endpoints answer on the method the Docker
/// Engine API defines (issue #619): on another one, a client got a 404 instead of the
/// "not supported" answer.
struct StubRouteMethodTests {
    private func withStubs(_ test: @escaping (Application) async throws -> Void) async throws {
        try await withApp(configure: { _ in }) { app in
            let regexRouter = app.regexRouter(with: app.logger)
            app.setRegexRouter(regexRouter)
            regexRouter.installMiddleware(on: app)
            try app.register(collection: SessionRoute())
            try app.register(collection: PluginsNameRoute())
            try app.register(collection: PluginsNameJsonRoute())
            try await test(app)
        }
    }

    @Test func theSessionGetsTheNotSupportedAnswer() async throws {
        try await withStubs { app in
            try await app.testing().test(.POST, "/v1.51/session") { res async in
                #expect(res.status == .internalServerError)
                #expect(res.body.string.contains("message"))
            }
        }
    }

    /// There are no plugins, so one asked for by name is not found, in dockerd's words.
    /// `docker inspect <missing>` relies on the 404 to say "no such object".
    @Test(arguments: [(HTTPMethod.DELETE, "/v1.51/plugins/some-plugin"), (.GET, "/v1.51/plugins/some-plugin/json")])
    func aPluginIsNotFound(method: HTTPMethod, path: String) async throws {
        try await withStubs { app in
            try await app.testing().test(method, path) { res async in
                #expect(res.status == .notFound)
                #expect(res.body.string == #"{"message":"plugin \"some-plugin\" not found"}"#)
            }
        }
    }

    @Test(arguments: [(HTTPMethod.GET, "/v1.51/session"), (.GET, "/v1.51/plugins/some-plugin")])
    func theFormerMethodIsNoLongerRegistered(method: HTTPMethod, path: String) async throws {
        try await withStubs { app in
            try await app.testing().test(method, path) { res async in
                #expect(res.status == .notFound)
            }
        }
    }
}
