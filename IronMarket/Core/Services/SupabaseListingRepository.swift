import Foundation

struct SupabaseListingRepository: ListingRepository {
    let config: SupabaseConfig
    var session: URLSession = .shared

    func fetchCategories() async throws -> [Category] {
        var components = URLComponents(url: config.url.appending(path: "rest/v1/categories"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "select", value: "id,slug,name,parent_id,icon_name,sort_order"),
            URLQueryItem(name: "order", value: "sort_order.asc")
        ]
        let categories: [Category] = try await get(components.url!)
        return categories
    }

    func fetchListings(filter: ListingFilter) async throws -> [Listing] {
        let listings: [Listing]
        if let coordinate = filter.userCoordinate {
            listings = try await fetchWithinRadius(filter: filter, coordinate: coordinate)
        } else {
            listings = try await fetchAllActive(filter: filter)
        }
        return try await attachImages(to: listings)
    }

    func fetchListing(id: UUID) async throws -> Listing? {
        var components = URLComponents(url: config.url.appending(path: "rest/v1/listings"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "select", value: "*,categories(slug),listing_images(listing_id,image_url,sort_order)"),
            URLQueryItem(name: "id", value: "eq.\(id.uuidString.lowercased())"),
            URLQueryItem(name: "status", value: "eq.active")
        ]
        let listings: [Listing] = try await get(components.url!)
        return listings.first
    }

    private func fetchWithinRadius(filter: ListingFilter, coordinate: Coordinate) async throws -> [Listing] {
        let endpoint = config.url.appending(path: "rest/v1/rpc/listings_within_radius")
        var body: [String: Any] = [
            "p_lat": coordinate.latitude,
            "p_lng": coordinate.longitude
        ]
        if let miles = filter.radius.miles {
            body["p_radius_miles"] = miles
        } else {
            body["p_radius_miles"] = NSNull()
        }
        if let slug = filter.selectedCategorySlug, !slug.isEmpty {
            body["p_category_slug"] = slug
        } else {
            body["p_category_slug"] = NSNull()
        }
        let search = filter.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if search.isEmpty {
            body["p_search"] = NSNull()
        } else {
            body["p_search"] = search
        }

        var request = try authorizedRequest(url: endpoint, method: "POST")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return try await send(request)
    }

    private func fetchAllActive(filter: ListingFilter) async throws -> [Listing] {
        var components = URLComponents(url: config.url.appending(path: "rest/v1/listings"), resolvingAgainstBaseURL: false)!
        var items = [
            URLQueryItem(name: "select", value: "*,categories(slug)"),
            URLQueryItem(name: "status", value: "eq.active"),
            URLQueryItem(name: "order", value: "created_at.desc")
        ]
        if let slug = filter.selectedCategorySlug, !slug.isEmpty {
            items.append(URLQueryItem(name: "categories.slug", value: "eq.\(slug)"))
            items[0] = URLQueryItem(name: "select", value: "*,categories!inner(slug)")
        }
        components.queryItems = items
        let listings: [Listing] = try await get(components.url!)
        return ListingQuery.apply(listings, filter: ListingFilter(
            searchQuery: filter.searchQuery,
            selectedCategorySlug: filter.selectedCategorySlug
        ))
    }

    private func attachImages(to listings: [Listing]) async throws -> [Listing] {
        guard !listings.isEmpty else { return listings }
        let ids = listings.map { $0.id.uuidString.lowercased() }.joined(separator: ",")
        var components = URLComponents(url: config.url.appending(path: "rest/v1/listing_images"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "select", value: "listing_id,image_url,sort_order"),
            URLQueryItem(name: "listing_id", value: "in.(\(ids))"),
            URLQueryItem(name: "order", value: "sort_order.asc")
        ]
        let images: [ListingImageDTO] = try await get(components.url!)
        let grouped = Dictionary(grouping: images, by: \.listingId)
        return listings.map { listing in
            var copy = listing
            copy.imageURLs = (grouped[listing.id] ?? [])
                .sorted { $0.sortOrder < $1.sortOrder }
                .compactMap(\.url)
            return copy
        }
    }

    private func get<T: Decodable>(_ url: URL) async throws -> T {
        let request = try authorizedRequest(url: url, method: "GET")
        return try await send(request)
    }

    private func authorizedRequest(url: URL, method: String) throws -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(config.publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(config.publishableKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("return=representation", forHTTPHeaderField: "Prefer")
        return request
    }

    private func send<T: Decodable>(_ request: URLRequest) async throws -> T {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ListingRepositoryError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw ListingRepositoryError.httpStatus(http.statusCode, body)
        }
        do {
            return try Self.decoder.decode(T.self, from: data)
        } catch {
            throw ListingRepositoryError.decoding(error)
        }
    }

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)
            if let date = iso8601Fractional.date(from: value) ?? iso8601.date(from: value) {
                return date
            }
            if let date = postgresFractional.date(from: value) ?? postgres.date(from: value) {
                return date
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid date \(value)")
        }
        return decoder
    }()

    private static let iso8601Fractional: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let iso8601: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    private static let postgresFractional: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSSSSSXXXXX"
        return formatter
    }()

    private static let postgres: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ssXXXXX"
        return formatter
    }()
}
