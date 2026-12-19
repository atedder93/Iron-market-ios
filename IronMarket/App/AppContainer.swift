import Foundation
import Observation

@MainActor
@Observable
final class AppContainer {
    let listingRepository: any ListingRepository
    let locationManager: LocationManager
    let usesMockData: Bool

    init(
        listingRepository: (any ListingRepository)? = nil,
        locationManager: LocationManager? = nil
    ) {
        self.locationManager = locationManager ?? LocationManager()
        if let listingRepository {
            self.listingRepository = listingRepository
            self.usesMockData = listingRepository is MockListingRepository
        } else if let config = SupabaseConfig.load() {
            self.listingRepository = SupabaseListingRepository(config: config)
            self.usesMockData = false
        } else {
            self.listingRepository = MockListingRepository()
            self.usesMockData = true
        }
    }
}
