import Testing

@testable import socktainer

struct DNSSidecarStopTests {
    /// The forwarder does not exit on SIGTERM, so any grace period is waited out in full by
    /// every network removal (five seconds with the default, on each `docker compose down`).
    @Test func aForwarderIsStoppedWithoutAGracePeriod() {
        #expect(NetworkDNSManager.sidecarStop.timeoutInSeconds == 0)
        #expect(NetworkDNSManager.sidecarStop.signal == nil)
    }
}
