import CoreLocation
import Foundation
import Observation

@MainActor
@Observable
final class LocationManager: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()

    var authorizationStatus: CLAuthorizationStatus
    var currentCoordinate: Coordinate?
    var lastErrorMessage: String?
    var isRequesting = false

    override init() {
        authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    var isAuthorized: Bool {
        authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
    }

    func requestWhenInUse() {
        lastErrorMessage = nil
        switch manager.authorizationStatus {
        case .notDetermined:
            isRequesting = true
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            refreshLocation()
        case .denied, .restricted:
            lastErrorMessage = "Location access is off. Choose a city instead, or enable Location in Settings."
        @unknown default:
            lastErrorMessage = "Location is unavailable right now."
        }
    }

    func refreshLocation() {
        guard isAuthorized else { return }
        isRequesting = true
        manager.requestLocation()
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            self.authorizationStatus = manager.authorizationStatus
            if self.isAuthorized {
                self.refreshLocation()
            } else if manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted {
                self.isRequesting = false
                self.lastErrorMessage = "Location access is off. Choose a city instead, or enable Location in Settings."
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            self.currentCoordinate = Coordinate(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            )
            self.isRequesting = false
            self.lastErrorMessage = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.isRequesting = false
            self.lastErrorMessage = "Could not read your current location. Pick a city to continue."
        }
    }
}
