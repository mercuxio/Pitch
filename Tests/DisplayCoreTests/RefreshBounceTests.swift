import CoreGraphics
import Testing

@testable import DisplayCore

struct RefreshBounceTests {
    private let current = makeMode(point: (1440, 900), pixel: (2880, 1800), id: 1)
    private let larger = makeMode(point: (1680, 1050), pixel: (3360, 2100), id: 2)
    private let largest = makeMode(point: (1920, 1200), pixel: (3840, 2400), id: 3)
    private let smaller = makeMode(point: (1280, 800), pixel: (2560, 1600), id: 4)

    private func bounce(
        current: DisplayMode, modes: [DisplayMode]
    ) -> (RefreshBounce, FakeConfigurator) {
        let enumerator = FakeEnumerator(
            modesByDisplay: [1: modes], currentByDisplay: [1: current])
        let configurator = FakeConfigurator()
        return (RefreshBounce(enumerator: enumerator, configurator: configurator), configurator)
    }

    @Test func theNearestLargerResolutionIsPreferredSoNoWindowHasToShrink() {
        let picked = RefreshBounce.neighbour(
            of: current, in: [smaller, current, largest, larger])
        #expect(picked == larger)
    }

    @Test func aSmallerResolutionIsUsedOnlyWhenNothingIsLarger() {
        #expect(RefreshBounce.neighbour(of: current, in: [current, smaller]) == smaller)
    }

    @Test func theSameRefreshRateBeatsANearerSizeAtAnotherRate() {
        let otherRate = makeMode(point: (1680, 1050), pixel: (3360, 2100), mHz: 30_000, id: 5)
        #expect(RefreshBounce.neighbour(of: current, in: [current, otherRate, largest]) == largest)
    }

    @Test func nothingUnsafeStretchedOrTheSameSizeIsVisited() {
        let unsafe = makeMode(point: (1680, 1050), pixel: (3360, 2100), safe: false, id: 5)
        let stretched = makeMode(point: (1920, 1200), pixel: (3840, 2160), id: 6, stretched: true)
        let sameSize = makeMode(point: (1440, 900), pixel: (1440, 900), id: 7)
        #expect(
            RefreshBounce.neighbour(of: current, in: [current, unsafe, stretched, sameSize]) == nil)
    }

    @Test func anUnlistedCurrentModeIsLeftAloneBecauseThereIsNoWayBack() {
        #expect(RefreshBounce.neighbour(of: current, in: [larger, smaller]) == nil)
    }

    @Test func theRoundTripGoesAwayAndBackForTheSessionOnly() {
        let (sut, configurator) = bounce(current: current, modes: [current, larger])

        sut.begin([1])
        #expect(sut.isInFlight)
        sut.finish()

        #expect(configurator.applications.map(\.plan) == [[1: larger], [1: current]])
        #expect(configurator.scopeSequence == [.session, .session])
        #expect(!sut.isInFlight)
    }

    @Test func aSecondBeginDoesNotForgetTheModeToReturnTo() {
        let (sut, configurator) = bounce(current: current, modes: [current, larger])

        sut.begin([1])
        sut.begin([1])
        sut.finish()

        #expect(configurator.applications.count == 2)
        #expect(configurator.applications.last?.plan == [1: current])
    }

    @Test func aFailedReturnFallsBackToTheSavedConfiguration() {
        let (sut, configurator) = bounce(current: current, modes: [current, larger])

        sut.begin([1])
        configurator.nextApplyError = .configurationFailed(code: 1)
        sut.finish()

        #expect(configurator.restoreCount == 1)
        #expect(!sut.isInFlight)
    }
}
