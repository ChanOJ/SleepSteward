@testable import SleepStewardAppCore
import Combine
import Testing

/// The pulsing badge is an overlay refreshed by these triggers: a stale "raised hand" stayed on
/// screen when only the other apps' assertions changed (2026-12-17).
@Suite struct BadgeRefreshTests {
    private struct Sources {
        let status = PassthroughSubject<Void, Never>()
        let blockers = PassthroughSubject<Void, Never>()
        let defaults = PassthroughSubject<Void, Never>()
        var count = Counter()
        var cancellable: AnyCancellable?

        final class Counter { var value = 0 }

        init() {
            let counter = count
            cancellable = BadgeRefresh.triggers(status: status, blockers: blockers, defaults: defaults)
                .sink { counter.value += 1 }
        }
    }

    @Test func aStatusChangeRefreshesTheBadge() {
        let sources = Sources()
        sources.status.send()
        #expect(sources.count.value == 1)
    }

    @Test func aChangeOfTheOtherAppsHoldingTheMacRefreshesTheBadge() {
        let sources = Sources()
        sources.blockers.send()
        #expect(sources.count.value == 1)
    }

    @Test func aSettingChangeRefreshesTheBadge() {
        let sources = Sources()
        sources.defaults.send()
        #expect(sources.count.value == 1)
    }
}
