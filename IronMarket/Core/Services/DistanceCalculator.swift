import Foundation

enum DistanceCalculator {
    /// Mean Earth radius in miles, matching `listings_within_radius`.
    static let earthRadiusMiles = 3958.7613

    static func miles(from origin: Coordinate, to destination: Coordinate) -> Double {
        let lat1 = origin.latitude * .pi / 180
        let lat2 = destination.latitude * .pi / 180
        let dLat = (destination.latitude - origin.latitude) * .pi / 180
        let dLng = (destination.longitude - origin.longitude) * .pi / 180

        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1) * cos(lat2) * sin(dLng / 2) * sin(dLng / 2)
        let c = 2 * asin(min(1, sqrt(a)))
        return earthRadiusMiles * c
    }
}
