import XCTest
@testable import IronMarket

final class DistanceCalculatorTests: XCTestCase {
    func testSamePointIsZeroMiles() {
        let charlotte = Coordinate(latitude: 35.2271, longitude: -80.8431)
        XCTAssertEqual(DistanceCalculator.miles(from: charlotte, to: charlotte), 0, accuracy: 0.0001)
    }

    func testCharlotteToAtlantaIsAbout227Miles() {
        let charlotte = Coordinate(latitude: 35.2271, longitude: -80.8431)
        let atlanta = Coordinate(latitude: 33.7490, longitude: -84.3880)
        let miles = DistanceCalculator.miles(from: charlotte, to: atlanta)
        XCTAssertEqual(miles, 227, accuracy: 8)
    }

    func testCharlotteToRaleighIsUnder200Miles() {
        let charlotte = Coordinate(latitude: 35.2271, longitude: -80.8431)
        let raleigh = Coordinate(latitude: 35.7796, longitude: -78.6382)
        let miles = DistanceCalculator.miles(from: charlotte, to: raleigh)
        XCTAssertGreaterThan(miles, 100)
        XCTAssertLessThan(miles, 160)
    }
}
