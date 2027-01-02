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
            "Containers", "ConfigFrom", "ConfigOnly", "Labels", "Status",
        ]
        #expect(Set(inspected.keys) == expected)
        #expect(inspected["ConfigOnly"] as? Bool == false)
        #expect((inspected["ConfigFrom"] as? [String: Any])?["Network"] as? String == "")
        #expect((inspected["Containers"] as? [String: Any])?.isEmpty == true, "there, empty, when no container is on it")
        #expect((inspected["IPAM"] as? [String: Any])?["Options"] is NSNull)
    }

    @Test func statusCountsTheAddressesInUseOnEachSubnet() {
        let config = [NetworkIPAMConfig(Subnet: "192.168.70.0/24", IPRange: nil, Gateway: "192.168.70.1", AuxiliaryAddresses: nil)]
        let status = RESTNetworkSummary.status(subnets: config, containers: 3)
        // The gateway and three containers, out of the 254 hosts of a /24.
        #expect(status.IPAM.Subnets["192.168.70.0/24"]?.IPsInUse == 4)
        #expect(status.IPAM.Subnets["192.168.70.0/24"]?.DynamicIPsAvailable == 250)
        #expect(RESTNetworkSummary.status(subnets: config, containers: 0).IPAM.Subnets["192.168.70.0/24"]?.IPsInUse == 1)
        // No subnet, an IPv6 one, or one that is not a prefix: nothing to count.
        let other = [
            NetworkIPAMConfig(Subnet: nil, IPRange: nil, Gateway: nil, AuxiliaryAddresses: nil),
            NetworkIPAMConfig(Subnet: "fd00::/64", IPRange: nil, Gateway: nil, AuxiliaryAddresses: nil),
            NetworkIPAMConfig(Subnet: "not-a-subnet", IPRange: nil, Gateway: nil, AuxiliaryAddresses: nil),
        ]
        #expect(RESTNetworkSummary.status(subnets: other, containers: 1).IPAM.Subnets.isEmpty)
    }

    @Test func aListedNetworkHasNoStatus() throws {
        #expect(try json(network(), listing: true)["Status"] == nil)
        #expect(try json(network())["Status"] != nil)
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
