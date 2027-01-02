import Foundation
import Vapor

public struct RESTNetworkSummary: Content {
    public let Name: String
    public let Id: String
    public let Created: String
    public let Scope: String
    public let Driver: String
    public let EnableIPv4: Bool
    public let EnableIPv6: Bool
    public let Internal: Bool
    public let Attachable: Bool
    public let Ingress: Bool
    public let IPAM: NetworkIPAM
    public let Options: [String: String]
    public let Containers: [String: NetworkContainer]?
    public let ConfigFrom: NetworkConfigReference?
    public let Labels: [String: String]
    /// The network's subnet and gateway, for socktainer's own use (subnet allocation): the
    /// Docker API has them in `IPAM.Config` only, so they are not encoded.
    public let Subnet: String?
    public let Gateway: String?

    /// Set in an encoder's `userInfo` for `GET /networks`, whose entries have no `Containers`;
    /// an inspect always has the key, empty when no container is on the network.
    static let listing = CodingUserInfoKey(rawValue: "socktainer.network.listing")!

    private enum MobyKeys: String, CodingKey {
        case ConfigOnly
    }

    /// moby's `network.Inspect` / `network.Summary` shape.
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(Name, forKey: .Name)
        try container.encode(Id, forKey: .Id)
        try container.encode(Created, forKey: .Created)
        try container.encode(Scope, forKey: .Scope)
        try container.encode(Driver, forKey: .Driver)
        try container.encode(EnableIPv4, forKey: .EnableIPv4)
        try container.encode(EnableIPv6, forKey: .EnableIPv6)
        try container.encode(Internal, forKey: .Internal)
        try container.encode(Attachable, forKey: .Attachable)
        try container.encode(Ingress, forKey: .Ingress)
        try container.encode(IPAM, forKey: .IPAM)
        try container.encode(Options, forKey: .Options)
        if encoder.userInfo[Self.listing] as? Bool != true {
            try container.encode(Containers ?? [:], forKey: .Containers)
        }
        // Config-only networks are a Swarm notion: always "not one, and from none".
        try container.encode(ConfigFrom ?? NetworkConfigReference(Network: ""), forKey: .ConfigFrom)
        try container.encode(Labels, forKey: .Labels)
        var moby = encoder.container(keyedBy: MobyKeys.self)
        try moby.encode(false, forKey: .ConfigOnly)
    }
}
