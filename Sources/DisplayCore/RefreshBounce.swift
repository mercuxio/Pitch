import CoreGraphics

/// A brief switch away from each display's resolution and straight back, to make
/// the window server rebuild the link after wake.
///
/// Holds no timer, like `RevertCoordinator`: the caller waits, then calls
/// `finish()`. Not thread-safe. Both switches are session scope, so the saved
/// configuration is never rewritten.
public final class RefreshBounce {
    private let enumerator: DisplayEnumerating
    private let configurator: DisplayConfiguring
    private var originals: [CGDirectDisplayID: DisplayMode] = [:]

    public var isInFlight: Bool { !originals.isEmpty }

    public init(enumerator: DisplayEnumerating, configurator: DisplayConfiguring) {
        self.enumerator = enumerator
        self.configurator = configurator
    }

    public func begin(_ ids: [CGDirectDisplayID]) {
        // A second begin would record the visited mode as the one to return to.
        guard originals.isEmpty else { return }
        for id in ids {
            guard let current = try? enumerator.currentMode(for: id),
                let modes = try? enumerator.modes(for: id),
                let away = Self.neighbour(of: current, in: modes)
            else { continue }
            // Recorded before applying: a change that timed out can still land.
            originals[id] = current
            try? configurator.apply([id: away], scope: .session)
        }
    }

    public func finish() {
        for (id, mode) in originals {
            do {
                try configurator.apply([id: mode], scope: .session)
            } catch {
                try? configurator.restoreDefaults()
            }
        }
        originals = [:]
    }

    /// The mode to visit, or nil if there is no safe way there and back: the
    /// current mode must itself be listed, or `finish` could not return to it.
    /// Larger is preferred, so no window has to shrink to fit.
    static func neighbour(of current: DisplayMode, in modes: [DisplayMode]) -> DisplayMode? {
        guard modes.contains(where: { $0.signature == current.signature }) else { return nil }
        func rank(_ mode: DisplayMode) -> (Int, Int, Int, Double) {
            let larger = mode.pointWidth >= current.pointWidth
                && mode.pointHeight >= current.pointHeight
            return (
                larger ? 0 : 1,
                mode.refreshMilliHz == current.refreshMilliHz ? 0 : 1,
                abs(mode.pointWidth * mode.pointHeight
                    - current.pointWidth * current.pointHeight),
                abs(mode.scale - current.scale))
        }
        return modes
            .filter {
                $0.isSafe && !$0.isStretched
                    && ($0.pointWidth, $0.pointHeight) != (current.pointWidth, current.pointHeight)
            }
            .min { rank($0) < rank($1) }
    }
}
