// Copyright (C) 2026 Darling developers
//
// What CLLocationUpdate and CLServiceSession tell an application, taken from a CLLocationManager.

@_exported import CoreLocation // Clang module
import Foundation

/// Why locations may be missing. The first two and requestInProgress are measured on macOS 26.
struct LocationConditions: Equatable, Sendable {
    var denied = false
    var deniedGlobally = false
    var restricted = false
    var requestInProgress = false
    var accuracyLimited = false

    init() {}

    init(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        deniedGlobally = !CLLocationManager.locationServicesEnabled()
        denied = deniedGlobally || status == .denied
        restricted = status == .restricted
        requestInProgress = !deniedGlobally && status == .notDetermined
        accuracyLimited = !denied && !restricted && !requestInProgress && manager.accuracyAuthorization == .reducedAccuracy
    }
}

/// Owns a CLLocationManager on the main thread, whose run loop calls the delegate. All members are used there only.
final class LocationFeed: NSObject, CLLocationManagerDelegate, @unchecked Sendable {
    enum Event {
        case conditions(LocationConditions)
        case location(CLLocation, LocationConditions)
        case unavailable(LocationConditions)
    }

    private var manager: CLLocationManager?
    private var last: LocationConditions?
    private let receive: @Sendable (Event) -> Void

    init(_ receive: @escaping @Sendable (Event) -> Void) {
        self.receive = receive
    }

    /// With reportsFirst false only later changes are reported.
    func start(reportsFirst: Bool = true, _ setUp: @escaping @Sendable (CLLocationManager) -> Void) {
        DispatchQueue.main.async {
            let manager = CLLocationManager()
            self.manager = manager
            manager.delegate = self
            if reportsFirst { self.reportConditions() } else { self.last = LocationConditions(manager) }
            setUp(manager)
        }
    }

    /// Keeps itself alive until the manager has let go of its delegate, which is not retained.
    func stop() {
        DispatchQueue.main.async {
            self.manager?.stopUpdatingLocation()
            self.manager?.delegate = nil
            self.manager = nil
        }
    }

    private func reportConditions() {
        guard let manager else { return }
        let now = LocationConditions(manager)
        if now == last { return }
        last = now
        receive(.conditions(now))
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        reportConditions()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let now = LocationConditions(manager)
        for location in locations { receive(.location(location, now)) }
    }

    // Foundation here does not import NSError as Error, so a method that takes an Error would not be the delegate's.
    @objc(locationManager:didFailWithError:)
    func locationManager(_ manager: CLLocationManager, didFailWithError error: NSError) {
        // A denial is reported by the conditions.
        if error.domain == kCLErrorDomain && error.code == CLError.locationUnknown.rawValue {
            receive(.unavailable(LocationConditions(manager)))
        }
    }
}

/// The iterator of a stream that a feed fills. The feed stops when the task is cancelled or the iterator is dropped;
/// the stream must not keep the feed alive, or leaving a loop early would never stop it.
struct FeedIterator<Element: Sendable> {
    private final class Owner {
        let feed: LocationFeed
        init(_ feed: LocationFeed) { self.feed = feed }
        deinit { feed.stop() }
    }

    private let owner: Owner
    private var elements: AsyncStream<Element>.Iterator

    init(_ limit: AsyncStream<Element>.Continuation.BufferingPolicy, _ convert: @escaping @Sendable (LocationFeed.Event) -> Element?,
         start: (LocationFeed) -> Void) {
        let (stream, continuation) = AsyncStream<Element>.makeStream(bufferingPolicy: limit)
        let feed = LocationFeed { event in
            if let element = convert(event) { continuation.yield(element) }
        }
        continuation.onTermination = { [weak feed] _ in feed?.stop() }
        owner = Owner(feed)
        elements = stream.makeAsyncIterator()
        start(feed)
    }

    mutating func next() async -> Element? {
        await elements.next()
    }
}
