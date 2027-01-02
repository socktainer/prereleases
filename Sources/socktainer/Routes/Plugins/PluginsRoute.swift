import Vapor

struct PluginsRoute: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        try routes.registerVersionedRoute(.GET, pattern: "/plugins", use: PluginsRoute.handler)
    }

    static func handler(_ req: Request) async throws -> Response {
        // No plugins: an empty list, as dockerd answers without any, so `docker plugin ls` works.
        var headers = HTTPHeaders()
        headers.replaceOrAdd(name: .contentType, value: "application/json")
        return Response(status: .ok, headers: headers, body: .init(string: "[]"))
    }
}
