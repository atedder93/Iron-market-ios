import CoreLocation
import Foundation

@MainActor
protocol ListingGeocoding: Sendable {
    func coordinate(city: String, region: String) async throws -> Coordinate
}

enum ListingGeocoderError: LocalizedError, Equatable {
    case notFound
    case failed

    var errorDescription: String? {
        switch self {
        case .notFound:
            return "Could not find that city and state. Pick a preset city or check the spelling."
        case .failed:
            return "Could not look up that location. Try again or pick a preset city."
        }
    }
}

@MainActor
struct ListingGeocoder: ListingGeocoding {
    func coordinate(city: String, region: String) async throws -> Coordinate {
        let cityName = city.trimmingCharacters(in: .whitespacesAndNewlines)
        let regionName = region.trimmingCharacters(in: .whitespacesAndNewlines)
        if let preset = Metro.presets.first(where: {
            $0.name.compare(cityName, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
                && $0.region.compare(regionName, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        }) {
            return preset.coordinate
        }

        let query = "\(cityName), \(regionName), US"
        do {
            let placemarks = try await CLGeocoder().geocodeAddressString(query)
            guard let location = placemarks.first?.location else {
                throw ListingGeocoderError.notFound
            }
            return Coordinate(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            )
        } catch let error as ListingGeocoderError {
            throw error
        } catch {
            throw ListingGeocoderError.failed
        }
    }
}

@MainActor
struct MockListingGeocoder: ListingGeocoding {
    var coordinate: Coordinate = Coordinate(latitude: 35.2271, longitude: -80.8431)
    var shouldFail = false

    func coordinate(city: String, region: String) async throws -> Coordinate {
        if shouldFail { throw ListingGeocoderError.notFound }
        if let preset = Metro.presets.first(where: {
            $0.name.compare(city, options: .caseInsensitive) == .orderedSame
                && $0.region.compare(region, options: .caseInsensitive) == .orderedSame
        }) {
            return preset.coordinate
        }
        return coordinate
    }
}
