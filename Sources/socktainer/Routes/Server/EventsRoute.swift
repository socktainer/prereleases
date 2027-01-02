import ContainerAPIClient
import NIOCore
import Vapor

struct EventsRoute: RouteCollection {
    let client: ClientHealthCheckProtocol
    func boot(routes: RoutesBuilder) throws {
        try routes.registerVersionedRoute(.GET, pattern: "/events", use: EventsRoute.handler(client: client))
    }

}

extension EventsRoute {
    /// The time a `since` or `until` value names: a Unix timestamp, an RFC 3339 date, or a
    /// duration counted back from now (`10m`). A value that is none of these is a 400, with
    /// moby's wording.
    static func time(_ value: String?, parameter: String) throws -> Date? {
        guard let value, !value.isEmpty else { return nil }
        guard let date = DockerBuildFilterUtility.parseUntilFilter(value) else {
            throw Abort(.badRequest, reason: "invalid value for '\(parameter)': invalid timestamp \"\(value)\"")
        }
        return date
    }

    static func handler(client: ClientHealthCheckProtocol) -> @Sendable (Request) async throws -> Response {
        { req in

            guard let broadcaster = req.application.storage[EventBroadcasterKey.self] else {
                throw Abort(.internalServerError, reason: "EventBroadcaster not configured")
            }
            // Decoded before the subscription: a malformed filter is a 400, not an open stream.
            let filter = try EventFilter(param: req.query["filters"] as String?)
            // `since` is validated but replays nothing: no event history is kept. `until` ends
            // the stream, so a window that is already over answers and closes at once.
            _ = try EventsRoute.time(req.query["since"] as String?, parameter: "since")
            let until = try EventsRoute.time(req.query["until"] as String?, parameter: "until")
            let stream = await broadcaster.stream(until: until)

            let response = Response(status: .ok)
            response.headers.add(name: .contentType, value: "application/json")
            let encoder = JSONEncoder()
            encoder.userInfo[DockerEvent.withoutDeprecatedFields] = DockerEvent.dropsDeprecatedFields(apiVersion: req.parameters.get("version"))

            response.body = .init(asyncStream: { writer in
                // Vapor queues a streaming response's head without flushing it,
                // so nothing reaches the client until the first event. Docker
                // flushes the headers right away, and clients wait on them:
                // `docker stats` (no arguments) blocks until its events
                // subscription is established. An empty write flushes the head
                // without framing a chunk, which would end the stream.
                do {
                    try await writer.write(.buffer(req.application.allocator.buffer(capacity: 0)))
                } catch {
                    // The client is already gone. End the response now, and drop
                    // the subscription by returning, instead of holding it until
                    // the next event's write fails. Writing .end rather than
                    // rethrowing: Vapor asserts if the writer is released without it.
                    _ = try? await writer.write(.end)
                    return
                }
                for await event in stream where filter.matches(event) {
                    if let json = try? encoder.encode(event) {
                        var buffer = req.application.allocator.buffer(capacity: json.count + 1)
                        buffer.writeBytes(json)
                        buffer.writeString("\n")
                        do {
                            try await writer.write(.buffer(buffer))
                        } catch is IOError {
                            req.logger.debug("Client disconnected (broken pipe)")
                            break
                        } catch let error as ChannelError where error == .ioOnClosedChannel {
                            req.logger.debug("Client disconnected (closed channel)")
                            break
                        } catch {
                            req.logger.warning("\(event) raised '\(error)'")
                        }
                    }
                }
                _ = try? await writer.write(.end)
            })

            return response

        }
    }
}
