import Vapor

struct SessionRoute: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        // POST in the Docker Engine API (a BuildKit session is opened by an upgrade request).
        try routes.registerVersionedRoute(.POST, pattern: "/session", use: SessionRoute.handler)
    }

    static func handler(_ req: Request) async throws -> Response {
        AppleContainerNotSupported.respond("Interactive session")
    }
}
