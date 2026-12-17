import Combine

/// What redraws the pulsing menu bar badge. It is an overlay on the status item, so nothing redraws
/// it by itself: the daemon status, the other apps holding the Mac awake (read by the app, not
/// part of the status) and the settings all change what it shows.
public enum BadgeRefresh {
    public static func triggers<Status: Publisher, Blockers: Publisher, Defaults: Publisher>(
        status: Status, blockers: Blockers, defaults: Defaults
    ) -> AnyPublisher<Void, Never>
    where Status.Failure == Never, Blockers.Failure == Never, Defaults.Failure == Never {
        status.map { _ in () }
            .merge(with: blockers.map { _ in () }, defaults.map { _ in () })
            .eraseToAnyPublisher()
    }
}
