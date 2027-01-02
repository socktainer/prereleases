import Foundation
import Testing
import Vapor

@testable import socktainer

/// `GET /events`: `until` ends the stream (issue #616) and an invalid `since` or `until` is
/// refused (issue #622).
struct EventsSinceUntilTests {
    private let event = DockerEvent.make(type: "container", action: "create", actorID: "abc", attributes: ["name": "web"])

    @Test func aWindowAlreadyOverEndsTheStreamAtOnce() async throws {
        let broadcaster = EventBroadcaster()
        let stream = await broadcaster.stream(until: Date(timeIntervalSinceNow: -5))
        let collected = Task {
            var events: [DockerEvent] = []
            for await event in stream { events.append(event) }
            return events
        }
        let events = try #require(await boundedValue(collected), "the stream must end by itself")
        #expect(events.isEmpty)
        #expect(try await pollUntil(timeoutSeconds: 2) { await broadcaster.subscriberCount == 0 }, "an ended stream drops its subscription")
    }

    @Test func theStreamEndsWhenUntilIsReached() async throws {
        let broadcaster = EventBroadcaster()
        let stream = await broadcaster.stream(until: Date(timeIntervalSinceNow: 0.4))
        await broadcaster.broadcast(event)
        let collected = Task {
            var events: [DockerEvent] = []
            for await event in stream { events.append(event) }
            return events
        }
        let events = try #require(await boundedValue(collected), "the stream must end at the cutoff")
        #expect(events.map(\.Actor.ID) == ["abc"], "what happened before the cutoff is delivered")
    }

    @Test func withoutUntilTheStreamStaysOpen() async throws {
        let broadcaster = EventBroadcaster()
        let stream = await broadcaster.stream()
        let first = Task { () -> String? in
            for await event in stream { return event.Actor.ID }
            return nil
        }
        try await Task.sleep(nanoseconds: 300_000_000)
        #expect(await broadcaster.subscriberCount == 1)
        await broadcaster.broadcast(event)
        #expect(try await boundedValue(first) == "abc")
    }

    @Test func timeValues() throws {
        #expect(try EventsRoute.time(nil, parameter: "since") == nil)
        #expect(try EventsRoute.time("", parameter: "since") == nil)
        #expect(try EventsRoute.time("1700000000", parameter: "since") == Date(timeIntervalSince1970: 1_700_000_000))
        let tenMinutesAgo = try #require(try EventsRoute.time("10m", parameter: "until"))
        #expect(abs(tenMinutesAgo.timeIntervalSinceNow + 600) < 5)
        #expect(try EventsRoute.time("2026-01-02T03:04:05Z", parameter: "until") != nil)
    }

    @Test func anInvalidTimeIsABadRequest() {
        do {
            _ = try EventsRoute.time("not-a-time", parameter: "since")
            Issue.record("expected an Abort")
        } catch let abort as Abort {
            #expect(abort.status == .badRequest)
            #expect(abort.reason.contains("invalid value for 'since'"))
        } catch {
            Issue.record("expected an Abort, got \(error)")
        }
    }
}
