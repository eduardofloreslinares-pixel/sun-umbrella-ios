import CoreLocation
import Foundation

/// Provides latitude/longitude and compass heading.
/// Falls back to Lima, Peru when location is unavailable, so the scene
/// always shows something sensible.
final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let fallbackLatitude = -12.0464   // Lima, Peru
    static let fallbackLongitude = -77.0428

    @Published var latitude: Double = fallbackLatitude
    @Published var longitude: Double = fallbackLongitude
    @Published var heading: Double = 0        // degrees clockwise from true north
    @Published var hasHeading = false
    @Published var hasLocation = false
    @Published var authorization: CLAuthorizationStatus = .notDetermined

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.headingFilter = 1
        authorization = manager.authorizationStatus
    }

    func requestAccess() {
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorization = manager.authorizationStatus
        if authorization == .authorizedWhenInUse || authorization == .authorizedAlways {
            manager.startUpdatingLocation()
            if CLLocationManager.headingAvailable() {
                manager.startUpdatingHeading()
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        latitude = latest.coordinate.latitude
        longitude = latest.coordinate.longitude
        hasLocation = true
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let value = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        heading = value
        hasHeading = true
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Keep the Lima fallback; the scene still works.
    }
}
