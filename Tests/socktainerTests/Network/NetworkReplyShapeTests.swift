import Foundation
import Testing

@testable import socktainer

/// A network is encoded with moby's keys: `ConfigOnly`, `ConfigFrom` and `IPAM.Options` are
/// always there, `Containers` in an inspect but not in a list, and socktainer's own `Subnet`
/// and `Gateway` are not sent.
struct NetworkReplyShapeTests {
    private func network(containers: [String: NetworkContainer]? = nil) -> RESTNetworkSummary {
        RESTNetworkSummary(
            Name: "mynet", Id: "mynet", Created: "2026-01-01T00:00:00.000Z", Scope: "local", Driver: "nat", EnableIPv4: true, EnableIPv6: false,
            Internal: false, Attachable: false, Ingress: false,
            IPAM: NetworkIPAM(Driver: "default", Config: []), Options: [:], Containers: containers, ConfigFrom: nil, Labels: [:],
            Subnet: "192.168.70.0/24", Gateway: "192.168.70.1")
    }

    private func json(_ network: RESTNetworkSummary, listing: Bool = false) throws -> [String: Any] {
        let encoder = JSONEncoder()
        if listing { encoder.userInfo[RESTNetworkSummary.listing] = true }
        return try #require(try JSONSerialization.jsonObject(with: encoder.encode(network)) as? [String: Any])
    }

    @Test func anInspectedNetworkHasMobysKeys() throws {
        let inspected = try json(network())
        let expected: Set<String> = [
            "Name", "Id", "Created", "Scope", "Driver", "EnableIPv4", "EnableIPv6", "Internal", "Attachable", "Ingress", "IPAM", "Options",
            "Containers", "ConfigFrom", "ConfigOnly", "Labels",
        ]
        #expect(Set(inspected.keys) == expected)
        #expect(inspected["ConfigOnly"] as? Bool == false)
        #expect((inspected["ConfigFrom"] as? [String: Any])?["Network"] as? String == "")
        #expect((inspected["Containers"] as? [String: Any])?.isEmpty == true, "there, empty, when no container is on it")
        #expect((inspected["IPAM"] as? [String: Any])?["Options"] is NSNull)
    }

    @Test func subnetAndGatewayStayInternal() throws {
        let inspected = try json(network())
        #expect(inspected["Subnet"] == nil && inspected["Gateway"] == nil)
        // Still there for the subnet allocator.
        #expect(network().Subnet == "192.168.70.0/24")
    }

    @Test func aListedNetworkHasNoContainers() throws {
        let attached = network(containers: ["abc": NetworkContainer(Name: "web", EndpointID: "", MacAddress: "", IPv4Address: "192.168.70.2/24", IPv6Address: "")])
        #expect(try json(attached, listing: true)["Containers"] == nil)
        #expect((try json(attached)["Containers"] as? [String: Any])?.count == 1)
    }
}
