import Foundation
import Testing

@testable import socktainer

/// The deprecated top-level `status`, `id` and `from` of an event are sent to clients older
/// than API 1.52 only: moby dropped them there.
struct EventDeprecatedFieldsTests {
    private let event = DockerEvent.make(type: "container", action: "create", actorID: "abc", attributes: ["name": "web", "image": "alpine"])

    private func keys(withoutDeprecated: Bool) throws -> Set<String> {
        let encoder = JSONEncoder()
        encoder.userInfo[DockerEvent.withoutDeprecatedFields] = withoutDeprecated
        return Set(try #require(try JSONSerialization.jsonObject(with: encoder.encode(event)) as? [String: Any]).keys)
    }

    @Test func anOlderClientStillGetsThem() throws {
        #expect(try keys(withoutDeprecated: false) == ["status", "id", "from", "Type", "Action", "Actor", "scope", "time", "timeNano"])
        // The default, for every other use of the type.
        let plain = Set(try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(event)) as? [String: Any]).keys)
        #expect(plain.contains("status") && plain.contains("id") && plain.contains("from"))
    }

    @Test func aNewerClientDoesNot() throws {
        #expect(try keys(withoutDeprecated: true) == ["Type", "Action", "Actor", "scope", "time", "timeNano"])
    }

    @Test(arguments: [("1.51", false), ("1.32", false), ("1.52", true), ("1.57", true), ("2.0", true)])
    func theVersionDecides(version: String, drops: Bool) {
        #expect(DockerEvent.dropsDeprecatedFields(apiVersion: version) == drops)
    }

    @Test func aRequestWithoutAVersionIsTheCurrentOne() {
        #expect(DockerEvent.dropsDeprecatedFields(apiVersion: nil))
    }
}
