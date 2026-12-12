import Foundation
import Testing

@testable import Pitch

/// When the after-wake refresh runs, and that it never leaves a switch open.
@MainActor
struct WakeRefreshTests {
    private final class Log {
        var events: [String] = []
    }

    private func withRefresh(
        _ log: Log, hold: Duration = .zero,
        _ body: (WakeRefresh) async -> Void
    ) async {
        let suite = "WakeRefreshTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        await body(
            WakeRefresh(
                begin: { log.events.append("begin") },
                finish: { log.events.append("finish") },
                defaults: defaults, settle: .zero, hold: hold))
    }

    @Test func itIsOffUntilTickedAndThenWakeDoesNothing() async {
        let log = Log()
        await withRefresh(log) { refresh in
            #expect(!refresh.isEnabled)
            refresh.wake()
            await refresh.run?.value
        }
        #expect(!log.events.contains("begin"))
    }

    @Test func aTickedWakeSwitchesAwayAndThenBack() async {
        let log = Log()
        await withRefresh(log) { refresh in
            refresh.isEnabled = true
            refresh.wake()
            await refresh.run?.value
        }
        // The leading finish is `wake` clearing anything left from before.
        #expect(log.events == ["finish", "begin", "finish"])
    }

    @Test func stoppingBeforeTheSwitchCancelsIt() async {
        let log = Log()
        await withRefresh(log) { refresh in
            refresh.isEnabled = true
            refresh.wake()
            let run = refresh.run
            refresh.stop()
            await run?.value
        }
        #expect(!log.events.contains("begin"))
    }

    @Test func stoppingPartWaySwitchesBackOnce() async {
        let log = Log()
        await withRefresh(log, hold: .seconds(60)) { refresh in
            refresh.isEnabled = true
            refresh.wake()
            for _ in 0..<1000 where !log.events.contains("begin") {
                try? await Task.sleep(for: .milliseconds(1))
            }
            let run = refresh.run
            refresh.stop()
            await run?.value
        }
        #expect(log.events == ["finish", "begin", "finish"])
    }
}
