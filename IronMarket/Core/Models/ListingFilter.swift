import Foundation

struct Coordinate: Hashable, Codable, Sendable {
    var latitude: Double
    var longitude: Double
}

struct Metro: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let region: String
    let coordinate: Coordinate

    var label: String { "\(name), \(region)" }

    static let presets: [Metro] = [
        Metro(id: "charlotte-nc", name: "Charlotte", region: "NC", coordinate: Coordinate(latitude: 35.2271, longitude: -80.8431)),
        Metro(id: "atlanta-ga", name: "Atlanta", region: "GA", coordinate: Coordinate(latitude: 33.7490, longitude: -84.3880)),
        Metro(id: "nashville-tn", name: "Nashville", region: "TN", coordinate: Coordinate(latitude: 36.1627, longitude: -86.7816)),
        Metro(id: "dallas-tx", name: "Dallas", region: "TX", coordinate: Coordinate(latitude: 32.7767, longitude: -96.7970)),
        Metro(id: "denver-co", name: "Denver", region: "CO", coordinate: Coordinate(latitude: 39.7392, longitude: -104.9903))
    ]
}

enum SearchRadius: Hashable, Sendable, CaseIterable, Identifiable {
    case miles25
    case miles50
    case miles100
    case miles250
    case any

    var id: String { label }

    var miles: Double? {
        switch self {
        case .miles25: 25
        case .miles50: 50
        case .miles100: 100
        case .miles250: 250
        case .any: nil
        }
    }

    var label: String {
        switch self {
        case .miles25: "25 mi"
        case .miles50: "50 mi"
        case .miles100: "100 mi"
        case .miles250: "250 mi"
        case .any: "Any"
        }
    }
}

enum LocationSource: Hashable, Sendable {
    case none
    case device
    case metro(Metro)
}

struct ListingFilter: Equatable, Sendable {
    var searchQuery: String = ""
    var selectedCategorySlug: String?
    var locationSource: LocationSource = .none
    var userCoordinate: Coordinate?
    var radius: SearchRadius = .any

    var isLocationActive: Bool {
        userCoordinate != nil
    }

    var locationSummary: String {
        switch locationSource {
        case .none:
            return "Anywhere"
        case .device:
            if let miles = radius.miles {
                return "Near me · \(Int(miles)) mi"
            }
            return "Near me"
        case .metro(let metro):
            if let miles = radius.miles {
                return "\(metro.name) · \(Int(miles)) mi"
            }
            return metro.label
        }
    }
}

enum ListingQuery {
    static func apply(_ listings: [Listing], filter: ListingFilter) -> [Listing] {
        var results = listings.filter { listing in
            matchesSearch(listing, query: filter.searchQuery)
                && matchesCategory(listing, slug: filter.selectedCategorySlug)
                && listing.status == "active"
        }

        if let origin = filter.userCoordinate {
            results = results.map { listing in
                var copy = listing
                copy.distanceMiles = DistanceCalculator.miles(from: origin, to: listing.coordinate)
                return copy
            }

            if let radius = filter.radius.miles {
                results = results.filter { ($0.distanceMiles ?? .greatestFiniteMagnitude) <= radius }
            }

            results.sort {
                let lhs = $0.distanceMiles ?? .greatestFiniteMagnitude
                let rhs = $1.distanceMiles ?? .greatestFiniteMagnitude
                if lhs == rhs {
                    return ($0.createdAt ?? .distantPast) > ($1.createdAt ?? .distantPast)
                }
                return lhs < rhs
            }
        }

        return results
    }

    static func matchesSearch(_ listing: Listing, query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        let haystacks = [
            listing.title,
            listing.description,
            listing.make ?? "",
            listing.model ?? "",
            listing.city,
            listing.region,
            listing.sellerDisplayName
        ]
        return haystacks.contains { $0.localizedCaseInsensitiveContains(trimmed) }
    }

    static func matchesCategory(_ listing: Listing, slug: String?) -> Bool {
        guard let slug, !slug.isEmpty else { return true }
        return listing.categorySlug == slug
    }
}
