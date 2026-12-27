import CoreLocation
import Foundation

@Observable
final class LocationService: NSObject, CLLocationManagerDelegate {
    var authorization: CLAuthorizationStatus
    var lastLocation: CLLocation?
    var lastError: String?
    var placeName: String?
    var placeTimeZone: String?

    private let manager = CLLocationManager()

    override init() {
        authorization = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    var isDenied: Bool {
        authorization == .denied || authorization == .restricted
    }

    func request() {
        lastError = nil
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            manager.requestLocation()
        case .denied, .restricted:
            lastError = "Location permission is off. Enable it in Settings, or keep using a saved spot."
        @unknown default:
            lastError = "Location is unavailable on this device."
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorization = manager.authorizationStatus
        if authorization == .authorizedWhenInUse || authorization == .authorizedAlways {
            manager.requestLocation()
        } else if isDenied {
            lastError = "Location permission is off. Enable it in Settings, or keep using a saved spot."
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        lastLocation = locations.last
        lastError = nil
        if let lastLocation {
            reverseGeocode(lastLocation)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        lastError = "Current location is unavailable. \(error.localizedDescription)"
    }

    private func reverseGeocode(_ location: CLLocation) {
        CLGeocoder().reverseGeocodeLocation(location) { [weak self] marks, _ in
            let mark = marks?.first
            self?.placeName = mark?.locality ?? mark?.name
            self?.placeTimeZone = mark?.timeZone?.identifier
        }
    }

    func coastLocation() -> CoastLocation? {
        guard let lastLocation else { return nil }
        let name = placeName ?? "Current location"
        return CoastLocation(
            name: name,
            detail: "Current location",
            country: "",
            latitude: lastLocation.coordinate.latitude,
            longitude: lastLocation.coordinate.longitude,
            marineLatitude: lastLocation.coordinate.latitude,
            marineLongitude: lastLocation.coordinate.longitude,
            timezone: placeTimeZone ?? TimeZone.current.identifier
        )
    }
}
