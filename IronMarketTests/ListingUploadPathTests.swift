import XCTest
@testable import IronMarket

final class ListingUploadPathTests: XCTestCase {
    func testObjectPathUsesLowercasedIdentifiersAndJPEGExtension() {
        let userId = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        let listingId = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
        let fileId = UUID(uuidString: "99999999-8888-7777-6666-555555555555")!

        let path = ListingStoragePath.objectPath(userId: userId, listingId: listingId, fileId: fileId)
        XCTAssertEqual(
            path,
            "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee/11111111-2222-3333-4444-555555555555/99999999-8888-7777-6666-555555555555.jpg"
        )
        XCTAssertEqual(path.split(separator: "/").first.map(String.init), userId.uuidString.lowercased())
    }

    func testPublicURLUsesListingImagesBucket() {
        let base = URL(string: "https://ipowhzwiagcydskvjxko.supabase.co")!
        let userId = UUID(uuidString: "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee")!
        let listingId = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
        let fileId = UUID(uuidString: "99999999-8888-7777-6666-555555555555")!

        let url = ListingStoragePath.publicURL(
            baseURL: base,
            userId: userId,
            listingId: listingId,
            fileId: fileId
        )
        XCTAssertEqual(
            url.absoluteString,
            "https://ipowhzwiagcydskvjxko.supabase.co/storage/v1/object/public/listing-images/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee/11111111-2222-3333-4444-555555555555/99999999-8888-7777-6666-555555555555.jpg"
        )
        XCTAssertEqual(
            ListingStoragePath.objectPath(fromPublicURL: url),
            "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee/11111111-2222-3333-4444-555555555555/99999999-8888-7777-6666-555555555555.jpg"
        )
    }
}
