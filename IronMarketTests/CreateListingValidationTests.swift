import XCTest
@testable import IronMarket

final class CreateListingValidationTests: XCTestCase {
    func testParsesWholeDollarAndCentPrices() {
        XCTAssertEqual(ListingPriceParser.cents(from: "28995"), 2_899_500)
        XCTAssertEqual(ListingPriceParser.cents(from: "$28,995"), 2_899_500)
        XCTAssertEqual(ListingPriceParser.cents(from: "28995.50"), 2_899_550)
        XCTAssertEqual(ListingPriceParser.cents(from: "1.99"), 199)
        XCTAssertEqual(ListingPriceParser.cents(from: "  $1,429.00 "), 142_900)
    }

    func testRejectsInvalidPrices() {
        XCTAssertNil(ListingPriceParser.cents(from: ""))
        XCTAssertNil(ListingPriceParser.cents(from: "abc"))
        XCTAssertNil(ListingPriceParser.cents(from: "12.345"))
        XCTAssertNil(ListingPriceParser.cents(from: "-10"))
        XCTAssertNil(ListingPriceParser.cents(from: "12.3.4"))
    }

    func testEmptyDraftReportsRequiredFieldErrors() {
        let errors = CreateListingValidation.fieldErrors(for: CreateListingDraft())
        XCTAssertEqual(errors["title"], "Enter a title.")
        XCTAssertEqual(errors["category"], "Choose a category.")
        XCTAssertEqual(errors["price"], "Enter a price in USD.")
        XCTAssertEqual(errors["description"], "Enter a description.")
        XCTAssertEqual(errors["city"], "Enter a city.")
        XCTAssertEqual(errors["region"], "Enter a state or region.")
        XCTAssertFalse(CreateListingValidation.isValid(CreateListingDraft()))
    }

    func testValidDraftPassesValidation() {
        XCTAssertTrue(CreateListingValidation.isValid(validDraft()))
        XCTAssertNil(CreateListingValidation.firstError(for: validDraft()))
    }

    func testRejectsZeroPriceAndShortCopy() {
        var draft = validDraft()
        draft.priceText = "0"
        draft.title = "Loader"
        draft.description = "Too short"
        let errors = CreateListingValidation.fieldErrors(for: draft)
        XCTAssertEqual(errors["price"], "Price must be greater than $0.")
        XCTAssertNotNil(errors["title"])
        XCTAssertNotNil(errors["description"])
    }

    func testRejectsOutOfRangeYearAndInvalidUsage() {
        var draft = validDraft()
        draft.yearText = "1800"
        draft.usageText = "12.5"
        let errors = CreateListingValidation.fieldErrors(for: draft, now: Date(timeIntervalSince1970: 1_798_000_000))
        XCTAssertNotNil(errors["year"])
        XCTAssertEqual(errors["usage"], "Enter hours or miles as a whole number.")
    }

    private func validDraft() -> CreateListingDraft {
        var draft = CreateListingDraft()
        draft.title = "2018 Caterpillar 320 GC"
        draft.categoryId = Category.seeded[2].id
        draft.priceText = "142500"
        draft.condition = .usedGood
        draft.yearText = "2018"
        draft.make = "Caterpillar"
        draft.model = "320 GC"
        draft.usageText = "4650"
        draft.usageUnit = .hours
        draft.description = "Contractor owned excavator with hydraulic thumb and enclosed cab."
        draft.city = "Charlotte"
        draft.region = "NC"
        return draft
    }
}
