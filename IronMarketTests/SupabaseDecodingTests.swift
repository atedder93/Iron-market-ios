import XCTest
@testable import IronMarket

final class SupabaseDecodingTests: XCTestCase {
    func testDecodesLiveCategoryShape() throws {
        let categories: [IronMarket.Category] = try decodeFixture("categories")
        XCTAssertEqual(categories.count, 4)
        XCTAssertEqual(categories.map(\.slug), ["vehicles", "machinery", "heavy-equipment", "power-sports"])
        XCTAssertEqual(categories.map(\.sortOrder), [1, 2, 3, 4])
        XCTAssertEqual(categories.first?.iconName, "car.fill")
        XCTAssertNil(categories.first?.parentId)
    }

    func testDecodesLiveListingsWithNestedCategoryAndImages() throws {
        let listings: [Listing] = try decodeFixture("listings")
        XCTAssertEqual(listings.count, 12)

        let ford = try XCTUnwrap(listings.first { $0.id.uuidString.lowercased() == "73426cc4-f31f-476c-bd4b-4d0550553d0d" })
        XCTAssertEqual(ford.sellerDisplayName, "Carolina Fleet Sales")
        XCTAssertEqual(ford.categorySlug, "vehicles")
        XCTAssertEqual(ford.priceCents, 2_899_500)
        XCTAssertEqual(ford.hoursOrMiles, 61_400)
        XCTAssertEqual(ford.hoursOrMilesUnit, "miles")
        XCTAssertEqual(ford.city, "Charlotte")
        XCTAssertNil(ford.sellerId)
        XCTAssertEqual(ford.imageURLs.count, 2)
        XCTAssertTrue(ford.imageURLs.allSatisfy { $0.host == "images.unsplash.com" })
        XCTAssertNotNil(ford.createdAt)
        XCTAssertNotNil(ford.updatedAt)

        XCTAssertTrue(listings.allSatisfy { !$0.categorySlug.isEmpty })
        XCTAssertTrue(listings.allSatisfy { !$0.imageURLs.isEmpty })
        XCTAssertEqual(Set(listings.map(\.categorySlug)), ["vehicles", "machinery", "heavy-equipment", "power-sports"])
    }

    func testDecodesLiveListingImagesSelectStar() throws {
        let images: [ListingImageDTO] = try decodeFixture("listing_images")
        XCTAssertEqual(images.count, 22)
        XCTAssertTrue(images.allSatisfy { $0.url?.host == "images.unsplash.com" })
        XCTAssertEqual(Set(images.map(\.listingId)).count, 12)
        XCTAssertTrue(images.contains { $0.sortOrder == 0 })
        XCTAssertTrue(images.contains { $0.sortOrder == 1 })
    }

    func testDecodesRadiusRPCIncludingIntegerDistance() throws {
        let listings: [Listing] = try decodeFixture("rpc_listings_within_radius")
        XCTAssertEqual(listings.count, 12)

        let charlotte = listings.filter { $0.city == "Charlotte" }
        XCTAssertEqual(charlotte.count, 2)
        XCTAssertTrue(charlotte.allSatisfy { $0.distanceMiles == 0 })
        XCTAssertTrue(listings.allSatisfy { $0.categorySlug.isEmpty == false })
        XCTAssertTrue(listings.contains { ($0.distanceMiles ?? 0) > 80 })

        let ford = try XCTUnwrap(listings.first { $0.make == "Ford" })
        XCTAssertEqual(ford.categorySlug, "vehicles")
        XCTAssertEqual(ford.priceCents, 2_899_500)
        XCTAssertEqual(ford.hoursOrMilesUnit, "miles")
        XCTAssertEqual(ford.sellerDisplayName, "Carolina Fleet Sales")
    }

    func testDecodesFilteredRadiusRPC() throws {
        let listings: [Listing] = try decodeFixture("rpc_listings_charlotte_vehicles")
        XCTAssertEqual(listings.count, 1)
        XCTAssertEqual(listings[0].categorySlug, "vehicles")
        XCTAssertEqual(listings[0].city, "Charlotte")
        XCTAssertEqual(listings[0].distanceMiles, 0)
        XCTAssertEqual(listings[0].title, "2019 Ford F-150 XLT SuperCrew 4x4")
    }

    private func decodeFixture<T: Decodable>(_ name: String) throws -> T {
        let bundle = Bundle(for: SupabaseDecodingTests.self)
        let url = try XCTUnwrap(
            bundle.url(forResource: name, withExtension: "json"),
            "Missing fixture \(name).json"
        )
        let data = try Data(contentsOf: url)
        return try SupabaseListingRepository.decoder.decode(T.self, from: data)
    }
}
