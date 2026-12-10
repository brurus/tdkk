import Foundation

enum WeatherService {
    static func geocode(_ q: String) async throws -> [GeoResult] {
        let enc = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? q
        guard let url = URL(string: "https://geocoding-api.open-meteo.com/v1/search?name=\(enc)&count=8&language=zh&format=json") else {
            throw URLError(.badURL)
        }
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode(GeocodeResponse.self, from: data).results ?? []
    }

    static func weather(lat: Double, lon: Double) async throws -> WeatherResponse {
        let s = "https://api.open-meteo.com/v1/forecast?latitude=\(lat)&longitude=\(lon)" +
            "&current=temperature_2m,relative_humidity_2m,pressure_msl,weather_code,wind_speed_10m,wind_direction_10m" +
            "&hourly=temperature_2m,relative_humidity_2m,pressure_msl,weather_code,wind_speed_10m,wind_direction_10m,precipitation" +
            "&daily=sunrise,sunset,temperature_2m_max,temperature_2m_min&timezone=auto&past_days=2&forecast_days=3"
        guard let url = URL(string: s) else { throw URLError(.badURL) }
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode(WeatherResponse.self, from: data)
    }
}

import CoreLocation

final class LocationHelper: NSObject, CLLocationManagerDelegate {
    private let mgr = CLLocationManager()
    private let geocoder = CLGeocoder()
    // 回调带区级地名：纬度、经度、显示名
    var onLocation: ((Double, Double, String) -> Void)?

    override init() {
        super.init()
        mgr.delegate = self
        mgr.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }
    func request() {
        mgr.requestWhenInUseAuthorization()
        mgr.requestLocation()
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let l = locations.last else { return }
        // 先用坐标拿天气，不等反查；反查完成后再补区名
        onLocation?(l.coordinate.latitude, l.coordinate.longitude, "当前位置")
        geocoder.reverseGeocodeLocation(l) { [weak self] marks, _ in
            guard let p = marks?.first else { return }
            let label = PlaceLabel(
                province: p.administrativeArea,
                city: p.locality,
                district: p.subLocality ?? p.locality
            )
            DispatchQueue.main.async {
                self?.onLocation?(l.coordinate.latitude, l.coordinate.longitude, label.display)
            }
        }
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
