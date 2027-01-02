import Foundation
import Testing

@testable import socktainer

/// The per-type usage `GET /system/df` returns from API 1.52 on: `docker system df` reads
/// nothing else from API 1.53, and printed zeros without it.
@Suite("SystemDFRoute — per-type disk usage")
struct SystemDFUsageTests {
    /// An item: its size, and whether it is in use.
    private struct Item: Codable, Sendable {
        let size: Int64
        let used: Bool
    }

    private let items = [Item(size: 10, used: true), Item(size: 20, used: false), Item(size: 5, used: false)]

    @Test("what is not active is reclaimable")
    func sumsItems() {
        let usage = DiskUsage(items, isActive: \.used, size: \.size)
        #expect(usage.TotalCount == 3)
        #expect(usage.ActiveCount == 1)
        #expect(usage.TotalSize == 35)
        #expect(usage.Reclaimable == 25)
        #expect(usage.Items.count == 3)
    }

    @Test("with a total of its own, as images sharing layers have, the active items are taken off it")
    func sharedTotal() {
        let usage = DiskUsage(items, totalSize: 30, isActive: \.used, size: \.size)
        #expect(usage.TotalSize == 30)
        #expect(usage.Reclaimable == 20)
        // Never negative, when the active items alone exceed the shared total.
        #expect(DiskUsage(items, totalSize: 4, isActive: \.used, size: \.size).Reclaimable == 0)
    }

    @Test("nothing to report is zeros, not absent fields")
    func empty() throws {
        let usage = DiskUsage([Item](), isActive: \.used, size: \.size)
        let json = String(decoding: try JSONEncoder().encode(usage), as: UTF8.self)
        for field in ["\"ActiveCount\":0", "\"TotalCount\":0", "\"Reclaimable\":0", "\"TotalSize\":0", "\"Items\":[]"] {
            #expect(json.contains(field))
        }
    }
}
