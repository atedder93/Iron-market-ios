import Foundation

protocol ListingRepository: Sendable {
    func fetchCategories() async throws -> [Category]
    func fetchListings(filter: ListingFilter) async throws -> [Listing]
    func fetchListing(id: UUID) async throws -> Listing?
}

enum ListingRepositoryError: LocalizedError {
    case invalidResponse
    case httpStatus(Int, String)
    case decoding(Error)
    case notFound

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "The server returned an unexpected response."
        case .httpStatus(let code, let body):
            return "Request failed (\(code)): \(body)"
        case .decoding:
            return "Could not read listing data."
        case .notFound:
            return "That listing is no longer available."
        }
    }
}
