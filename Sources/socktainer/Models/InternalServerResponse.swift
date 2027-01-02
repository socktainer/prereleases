import Vapor

struct AppleContainerNotSupported {
    static func respond(_ feature: String) -> Response {
        let json = "{\"message\": \"\(feature) is not supported in Apple container\"}"
        var headers = HTTPHeaders()
        headers.replaceOrAdd(name: .contentType, value: "application/json")
        return Response(status: .internalServerError, headers: headers, body: .init(string: json))
    }
}

struct NotImplemented {
    static func respond(_ endpoint: String, _ method: String) -> Response {
        let json = "{\"message\": \"Method \(method) to \(endpoint) is not implemented by socktainer at the moment\"}"
        var headers = HTTPHeaders()
        headers.replaceOrAdd(name: .contentType, value: "application/json")
        return Response(status: .internalServerError, headers: headers, body: .init(string: json))
    }
}

/// The answer to any request about a plugin by its name. There are no plugins here, so, as
/// dockerd says of one it does not have, it is not found. `docker inspect <name>` asks for a
/// plugin of that name when nothing else has it, and reports "no such object" on a 404.
struct PluginNotFound {
    static func respond(_ req: Request) -> Response {
        let name = req.parameters.get("name") ?? ""
        let body = (try? JSONEncoder().encode(["message": "plugin \"\(name)\" not found"])) ?? Data()
        var headers = HTTPHeaders()
        headers.replaceOrAdd(name: .contentType, value: "application/json")
        return Response(status: .notFound, headers: headers, body: .init(data: body))
    }
}
