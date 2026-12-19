import XCTest
@testable import IronMarket

final class ListingFilterTests: XCTestCase {
    private let listings = MockListingRepository.seededListings

    func testCategoryFilteringKeepsOnlyMatchingSlug() {
        var filter = ListingFilter()
        filter.selectedCategorySlug = "heavy-equipment"
        let results = ListingQuery.apply(listings, filter: filter)
        XCTAssertFalse(results.isEmpty)
        XCTAssertTrue(results.allSatisfy { $0.categorySlug == "heavy-equipment" })
        XCTAssertEqual(results.count, 3)
    }

    func testAllCategoryReturnsEverySeededListing() {
        let results = ListingQuery.apply(listings, filter: ListingFilter())
        XCTAssertEqual(results.count, 12)
    }

    func testRadiusFilteringAroundCharlotte() {
        var filter = ListingFilter()
        filter.userCoordinate = Metro.presets.first { $0.id == "charlotte-nc" }?.coordinate
        filter.locationSource = .metro(Metro.presets[0])
        filter.radius = .miles50

        let results = ListingQuery.apply(listings, filter: filter)
        XCTAssertFalse(results.isEmpty)
        XCTAssertTrue(results.allSatisfy { ($0.distanceMiles ?? 999) <= 50 })
        XCTAssertTrue(results.contains { $0.city == "Charlotte" })
        XCTAssertFalse(results.contains { $0.city == "Dallas" })
        XCTAssertFalse(results.contains { $0.city == "Denver" })
    }

    func testAnyRadiusKeepsDistantListingsAndSortsByDistance() {
        var filter = ListingFilter()
        filter.userCoordinate = Coordinate(latitude: 35.2271, longitude: -80.8431)
        filter.radius = .any

        let results = ListingQuery.apply(listings, filter: filter)
        XCTAssertEqual(results.count, 12)
        let distances = results.compactMap(\.distanceMiles)
        XCTAssertEqual(distances, distances.sorted())
        XCTAssertEqual(results.first?.city, "Charlotte")
    }

    func testSearchMatchingTitleMakeModelAndCity() {
        var filter = ListingFilter()
        filter.searchQuery = "Caterpillar"
        let catResults = ListingQuery.apply(listings, filter: filter)
        XCTAssertEqual(catResults.count, 2)
        XCTAssertTrue(catResults.allSatisfy { $0.make == "Caterpillar" })

        filter.searchQuery = "nashville"
        let cityResults = ListingQuery.apply(listings, filter: filter)
        XCTAssertEqual(cityResults.count, 1)
        XCTAssertEqual(cityResults.first?.city, "Nashville")

        filter.searchQuery = "Tacoma"
        let modelResults = ListingQuery.apply(listings, filter: filter)
        XCTAssertEqual(modelResults.count, 1)
        XCTAssertEqual(modelResults.first?.model, "Tacoma TRD Off-Road")
    }

    func testCategoryAndRadiusTogether() {
        var filter = ListingFilter()
        filter.selectedCategorySlug = "vehicles"
        filter.userCoordinate = Coordinate(latitude: 35.2271, longitude: -80.8431)
        filter.radius = .miles100

        let results = ListingQuery.apply(listings, filter: filter)
        XCTAssertTrue(results.allSatisfy { $0.categorySlug == "vehicles" })
        XCTAssertTrue(results.allSatisfy { ($0.distanceMiles ?? 999) <= 100 })
        XCTAssertTrue(results.contains { $0.city == "Charlotte" })
        XCTAssertFalse(results.contains { $0.city == "Raleigh" })
    }
}
