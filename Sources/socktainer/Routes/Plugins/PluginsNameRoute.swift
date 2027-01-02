import Vapor

struct PluginsNameRoute: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        // The API's operation on a plugin itself is its removal; inspecting one is GET /plugins/{name}/json.
        try routes.registerVersionedRoute(.DELETE, pattern: "/plugins/{name}", use: PluginsNameRoute.handler)
    }

    static func handler(_ req: Request) async throws -> Response {
        NotImplemented.respond("/plugins/{name}", req.method.rawValue)
    }
}
