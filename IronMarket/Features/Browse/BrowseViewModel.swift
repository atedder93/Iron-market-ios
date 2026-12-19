import Foundation
import Observation

@MainActor
@Observable
final class BrowseViewModel {
    private let repository: any ListingRepository
    let locationManager: LocationManager

    var categories: [Category] = Category.seeded
    var listings: [Listing] = []
    var filter = ListingFilter()
    var isLoading = false
    var errorMessage: String?
    var isLocationSheetPresented = false

    init(repository: any ListingRepository, locationManager: LocationManager) {
        self.repository = repository
        self.locationManager = locationManager
    }

    var searchQuery: String {
        get { filter.searchQuery }
        set {
            filter.searchQuery = newValue
        }
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        do {
            async let categoriesTask = repository.fetchCategories()
            async let listingsTask = repository.fetchListings(filter: filter)
            categories = try await categoriesTask
            listings = try await listingsTask
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func selectCategory(_ slug: String?) async {
        filter.selectedCategorySlug = slug
        await load()
    }

    func applySearch() async {
        await load()
    }

    func useDeviceLocation() async {
        locationManager.requestWhenInUse()
        if let coordinate = locationManager.currentCoordinate {
            apply(coordinate: coordinate, source: .device)
            await load()
        }
    }

    func applyDeviceCoordinateIfAvailable() async {
        guard filter.locationSource == .device, let coordinate = locationManager.currentCoordinate else { return }
        filter.userCoordinate = coordinate
        await load()
    }

    func selectMetro(_ metro: Metro) async {
        apply(coordinate: metro.coordinate, source: .metro(metro))
        await load()
    }

    func selectRadius(_ radius: SearchRadius) async {
        filter.radius = radius
        if filter.userCoordinate != nil {
            await load()
        }
    }

    func clearLocation() async {
        filter.locationSource = .none
        filter.userCoordinate = nil
        filter.radius = .any
        await load()
    }

    private func apply(coordinate: Coordinate, source: LocationSource) {
        filter.userCoordinate = coordinate
        filter.locationSource = source
        if filter.radius == .any {
            filter.radius = .miles50
        }
    }
}
