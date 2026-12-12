import AppKit

/// What the gear menu needs of the after-wake refresh — a protocol for the same
/// reason as `UpdateChecking`: so a test never writes real preferences.
@MainActor
protocol WakeRefreshing: AnyObject {
    var isEnabled: Bool { get set }
}

/// Times the after-wake display refresh. The switching itself is the injected
/// `begin` and `finish`, because the controller owns every write to the hardware.
@MainActor
final class WakeRefresh: WakeRefreshing {
    private static let key = "refreshDisplayAfterWake"

    private let begin: () -> Void
    private let finish: () -> Void
    private let defaults: UserDefaults
    private let settle: Duration
    private let hold: Duration
    private(set) var run: Task<Void, Never>?

    /// - Parameter settle: how long after wake to wait before touching a display.
    /// - Parameter hold: how long to stay on the other resolution.
    init(
        begin: @escaping () -> Void, finish: @escaping () -> Void,
        defaults: UserDefaults = .standard,
        settle: Duration = .seconds(3), hold: Duration = .seconds(1)
    ) {
        self.begin = begin
        self.finish = finish
        self.defaults = defaults
        self.settle = settle
        self.hold = hold
    }

    /// Off unless ticked: it changes what is on screen without being asked.
    var isEnabled: Bool {
        get { defaults.bool(forKey: Self.key) }
        set { defaults.set(newValue, forKey: Self.key) }
    }

    /// Never unregistered: this lives as long as the app.
    func observeWake() {
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.wake() }
        }
    }

    func wake() {
        stop()
        guard isEnabled else { return }
        run = Task { [weak self, settle, hold] in
            do {
                try await Task.sleep(for: settle)
                // A sleep that had already elapsed returns normally even when
                // cancelled before this line ran, so ask again.
                try Task.checkCancellation()
                self?.begin()
                try await Task.sleep(for: hold)
                try Task.checkCancellation()
                self?.finish()
            } catch {
                // Cancelled by `stop`, which has already switched back.
            }
        }
    }

    /// Drop anything scheduled, and switch back now if part-way through.
    /// `finish` must be harmless when nothing was begun.
    func stop() {
        run?.cancel()
        run = nil
        finish()
    }
}
