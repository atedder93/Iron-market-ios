import Foundation

struct Listing: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    let sellerId: UUID?
    let sellerDisplayName: String
    let categoryId: UUID
    var categorySlug: String
    let title: String
    let description: String
    let priceCents: Int64
    let currency: String
    let condition: String
    let year: Int?
    let make: String?
    let model: String?
    let hoursOrMiles: Int?
    let hoursOrMilesUnit: String?
    let city: String
    let region: String
    let country: String
    let latitude: Double
    let longitude: Double
    let status: String
    let createdAt: Date?
    let updatedAt: Date?
    var distanceMiles: Double?
    var imageURLs: [URL]

    var coordinate: Coordinate {
        Coordinate(latitude: latitude, longitude: longitude)
    }

    var locationLabel: String {
        "\(city), \(region)"
    }

    var usageLabel: String? {
        guard let hoursOrMiles else { return nil }
        let unit = (hoursOrMilesUnit ?? "").lowercased()
        let formatted = hoursOrMiles.formatted()
        if unit == "hours" {
            return "\(formatted) hrs"
        }
        if unit == "miles" {
            return "\(formatted) mi"
        }
        return formatted
    }

    var yearUsageLabel: String {
        let yearText = year.map(String.init)
        switch (yearText, usageLabel) {
        case let (year?, usage?):
            return "\(year) · \(usage)"
        case let (year?, nil):
            return year
        case let (nil, usage?):
            return usage
        default:
            return condition
        }
    }

    enum CodingKeys: String, CodingKey {
        case id
        case sellerId = "seller_id"
        case sellerDisplayName = "seller_display_name"
        case categoryId = "category_id"
        case categorySlug = "category_slug"
        case title, description
        case priceCents = "price_cents"
        case currency, condition, year, make, model
        case hoursOrMiles = "hours_or_miles"
        case hoursOrMilesUnit = "hours_or_miles_unit"
        case city, region, country, latitude, longitude, status
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case distanceMiles = "distance_miles"
        case imageURLs = "image_urls"
        case categories
        case listingImages = "listing_images"
    }

    init(
        id: UUID,
        sellerId: UUID?,
        sellerDisplayName: String,
        categoryId: UUID,
        categorySlug: String,
        title: String,
        description: String,
        priceCents: Int64,
        currency: String = "USD",
        condition: String,
        year: Int?,
        make: String?,
        model: String?,
        hoursOrMiles: Int?,
        hoursOrMilesUnit: String?,
        city: String,
        region: String,
        country: String = "US",
        latitude: Double,
        longitude: Double,
        status: String = "active",
        createdAt: Date? = nil,
        updatedAt: Date? = nil,
        distanceMiles: Double? = nil,
        imageURLs: [URL] = []
    ) {
        self.id = id
        self.sellerId = sellerId
        self.sellerDisplayName = sellerDisplayName
        self.categoryId = categoryId
        self.categorySlug = categorySlug
        self.title = title
        self.description = description
        self.priceCents = priceCents
        self.currency = currency
        self.condition = condition
        self.year = year
        self.make = make
        self.model = model
        self.hoursOrMiles = hoursOrMiles
        self.hoursOrMilesUnit = hoursOrMilesUnit
        self.city = city
        self.region = region
        self.country = country
        self.latitude = latitude
        self.longitude = longitude
        self.status = status
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.distanceMiles = distanceMiles
        self.imageURLs = imageURLs
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        sellerId = try container.decodeIfPresent(UUID.self, forKey: .sellerId)
        sellerDisplayName = try container.decode(String.self, forKey: .sellerDisplayName)
        categoryId = try container.decode(UUID.self, forKey: .categoryId)
        title = try container.decode(String.self, forKey: .title)
        description = try container.decode(String.self, forKey: .description)
        priceCents = try container.decode(Int64.self, forKey: .priceCents)
        currency = try container.decodeIfPresent(String.self, forKey: .currency) ?? "USD"
        condition = try container.decode(String.self, forKey: .condition)
        year = try container.decodeIfPresent(Int.self, forKey: .year)
        make = try container.decodeIfPresent(String.self, forKey: .make)
        model = try container.decodeIfPresent(String.self, forKey: .model)
        hoursOrMiles = try container.decodeIfPresent(Int.self, forKey: .hoursOrMiles)
        hoursOrMilesUnit = try container.decodeIfPresent(String.self, forKey: .hoursOrMilesUnit)
        city = try container.decode(String.self, forKey: .city)
        region = try container.decode(String.self, forKey: .region)
        country = try container.decodeIfPresent(String.self, forKey: .country) ?? "US"
        latitude = try container.decode(Double.self, forKey: .latitude)
        longitude = try container.decode(Double.self, forKey: .longitude)
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? "active"
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt)
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt)
        distanceMiles = try container.decodeIfPresent(Double.self, forKey: .distanceMiles)

        if let slug = try container.decodeIfPresent(String.self, forKey: .categorySlug) {
            categorySlug = slug
        } else if let nested = try container.decodeIfPresent(NestedCategory.self, forKey: .categories) {
            categorySlug = nested.slug
        } else {
            categorySlug = ""
        }

        if let urls = try container.decodeIfPresent([URL].self, forKey: .imageURLs) {
            imageURLs = urls
        } else if let images = try container.decodeIfPresent([ListingImageDTO].self, forKey: .listingImages) {
            imageURLs = images.sorted { $0.sortOrder < $1.sortOrder }.compactMap(\.url)
        } else {
            imageURLs = []
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encodeIfPresent(sellerId, forKey: .sellerId)
        try container.encode(sellerDisplayName, forKey: .sellerDisplayName)
        try container.encode(categoryId, forKey: .categoryId)
        try container.encode(categorySlug, forKey: .categorySlug)
        try container.encode(title, forKey: .title)
        try container.encode(description, forKey: .description)
        try container.encode(priceCents, forKey: .priceCents)
        try container.encode(currency, forKey: .currency)
        try container.encode(condition, forKey: .condition)
        try container.encodeIfPresent(year, forKey: .year)
        try container.encodeIfPresent(make, forKey: .make)
        try container.encodeIfPresent(model, forKey: .model)
        try container.encodeIfPresent(hoursOrMiles, forKey: .hoursOrMiles)
        try container.encodeIfPresent(hoursOrMilesUnit, forKey: .hoursOrMilesUnit)
        try container.encode(city, forKey: .city)
        try container.encode(region, forKey: .region)
        try container.encode(country, forKey: .country)
        try container.encode(latitude, forKey: .latitude)
        try container.encode(longitude, forKey: .longitude)
        try container.encode(status, forKey: .status)
        try container.encodeIfPresent(createdAt, forKey: .createdAt)
        try container.encodeIfPresent(updatedAt, forKey: .updatedAt)
        try container.encodeIfPresent(distanceMiles, forKey: .distanceMiles)
        try container.encode(imageURLs, forKey: .imageURLs)
    }
}

private struct NestedCategory: Decodable {
    let slug: String
}

struct ListingImageDTO: Decodable, Sendable {
    let listingId: UUID
    let imageURL: String
    let sortOrder: Int

    var url: URL? { URL(string: imageURL) }

    enum CodingKeys: String, CodingKey {
        case listingId = "listing_id"
        case imageURL = "image_url"
        case sortOrder = "sort_order"
    }
}
