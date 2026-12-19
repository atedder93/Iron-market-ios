import Foundation

enum ListingCondition: String, CaseIterable, Identifiable, Sendable {
    case new = "New"
    case usedExcellent = "Used - Excellent"
    case usedGood = "Used - Good"
    case usedFair = "Used - Fair"
    case forParts = "For Parts"

    var id: String { rawValue }
}

enum ListingUsageUnit: String, CaseIterable, Identifiable, Sendable {
    case hours
    case miles

    var id: String { rawValue }

    var label: String {
        switch self {
        case .hours: "Hours"
        case .miles: "Miles"
        }
    }
}

enum ListingStatus: String, Sendable {
    case draft
    case active
    case sold
    case archived

    var badgeTitle: String {
        switch self {
        case .draft: "Draft"
        case .active: "Active"
        case .sold: "Sold"
        case .archived: "Archived"
        }
    }
}

enum ListingPriceParser {
    /// Parses a USD amount such as `28995`, `$28,995`, or `28995.50` into integer cents.
    static func cents(from raw: String) -> Int64? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        var cleaned = trimmed
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: " ", with: "")
        if cleaned.hasPrefix("+") {
            cleaned.removeFirst()
        }
        guard !cleaned.isEmpty, cleaned != ".", cleaned != "-" else { return nil }

        let allowed = CharacterSet(charactersIn: "0123456789.")
        guard cleaned.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return nil }
        guard cleaned.filter({ $0 == "." }).count <= 1 else { return nil }

        let parts = cleaned.split(separator: ".", omittingEmptySubsequences: false)
        if parts.count == 2, parts[1].count > 2 { return nil }

        guard let decimal = Decimal(string: cleaned, locale: Locale(identifier: "en_US_POSIX")) else {
            return nil
        }
        if decimal < 0 { return nil }

        var cents = decimal * 100
        var rounded = Decimal()
        NSDecimalRound(&rounded, &cents, 0, .plain)
        return NSDecimalNumber(decimal: rounded).int64Value
    }
}

struct CreateListingDraft: Equatable, Sendable {
    var title = ""
    var categoryId: UUID?
    var priceText = ""
    var condition: ListingCondition = .usedGood
    var yearText = ""
    var make = ""
    var model = ""
    var usageText = ""
    var usageUnit: ListingUsageUnit = .hours
    var description = ""
    var city = ""
    var region = ""
    var latitude: Double?
    var longitude: Double?
    var photoCount = 0

    var parsedPriceCents: Int64? {
        ListingPriceParser.cents(from: priceText)
    }

    var parsedYear: Int? {
        let trimmed = yearText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return Int(trimmed)
    }

    var parsedUsage: Int? {
        let trimmed = usageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return Int(trimmed)
    }
}

enum CreateListingValidation {
    static let maxPhotos = 6
    static let minTitleLength = 8
    static let minDescriptionLength = 20

    static func fieldErrors(for draft: CreateListingDraft, now: Date = .now) -> [String: String] {
        var errors: [String: String] = [:]

        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if title.isEmpty {
            errors["title"] = "Enter a title."
        } else if title.count < minTitleLength {
            errors["title"] = "Title must be at least \(minTitleLength) characters."
        }

        if draft.categoryId == nil {
            errors["category"] = "Choose a category."
        }

        if draft.priceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errors["price"] = "Enter a price in USD."
        } else if let cents = draft.parsedPriceCents {
            if cents <= 0 {
                errors["price"] = "Price must be greater than $0."
            }
        } else {
            errors["price"] = "Enter a valid price, such as 28995 or 28995.50."
        }

        let yearText = draft.yearText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !yearText.isEmpty {
            if let year = draft.parsedYear {
                let currentYear = Calendar.current.component(.year, from: now)
                if year < 1900 || year > currentYear + 1 {
                    errors["year"] = "Enter a year between 1900 and \(currentYear + 1)."
                }
            } else {
                errors["year"] = "Enter a valid year."
            }
        }

        let usageText = draft.usageText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !usageText.isEmpty {
            if let usage = draft.parsedUsage {
                if usage < 0 {
                    errors["usage"] = "Usage cannot be negative."
                }
            } else {
                errors["usage"] = "Enter hours or miles as a whole number."
            }
        }

        let description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines)
        if description.isEmpty {
            errors["description"] = "Enter a description."
        } else if description.count < minDescriptionLength {
            errors["description"] = "Description must be at least \(minDescriptionLength) characters."
        }

        if draft.city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errors["city"] = "Enter a city."
        }
        if draft.region.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errors["region"] = "Enter a state or region."
        }

        if draft.photoCount > maxPhotos {
            errors["photos"] = "You can add up to \(maxPhotos) photos."
        }

        return errors
    }

    static func firstError(for draft: CreateListingDraft, now: Date = .now) -> String? {
        let errors = fieldErrors(for: draft, now: now)
        let order = ["photos", "title", "category", "price", "year", "usage", "description", "city", "region"]
        for key in order {
            if let message = errors[key] { return message }
        }
        return errors.values.first
    }

    static func isValid(_ draft: CreateListingDraft, now: Date = .now) -> Bool {
        fieldErrors(for: draft, now: now).isEmpty
    }
}

struct ListingInsert: Encodable, Sendable {
    var sellerId: UUID
    var sellerDisplayName: String
    var categoryId: UUID
    var title: String
    var description: String
    var priceCents: Int64
    var currency: String
    var condition: String
    var year: Int?
    var make: String?
    var model: String?
    var hoursOrMiles: Int?
    var hoursOrMilesUnit: String?
    var city: String
    var region: String
    var country: String
    var latitude: Double
    var longitude: Double
    var status: String

    enum CodingKeys: String, CodingKey {
        case sellerId = "seller_id"
        case sellerDisplayName = "seller_display_name"
        case categoryId = "category_id"
        case title, description
        case priceCents = "price_cents"
        case currency, condition, year, make, model
        case hoursOrMiles = "hours_or_miles"
        case hoursOrMilesUnit = "hours_or_miles_unit"
        case city, region, country, latitude, longitude, status
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(sellerId.uuidString.lowercased(), forKey: .sellerId)
        try container.encode(sellerDisplayName, forKey: .sellerDisplayName)
        try container.encode(categoryId.uuidString.lowercased(), forKey: .categoryId)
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
    }
}

struct ListingImageInsert: Encodable, Sendable {
    var listingId: UUID
    var imageURL: String
    var sortOrder: Int

    enum CodingKeys: String, CodingKey {
        case listingId = "listing_id"
        case imageURL = "image_url"
        case sortOrder = "sort_order"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(listingId.uuidString.lowercased(), forKey: .listingId)
        try container.encode(imageURL, forKey: .imageURL)
        try container.encode(sortOrder, forKey: .sortOrder)
    }
}

struct ListingStatusUpdate: Encodable, Sendable {
    var status: String
}

extension Listing {
    var listingStatus: ListingStatus {
        ListingStatus(rawValue: status.lowercased()) ?? .active
    }

    var isSold: Bool { listingStatus == .sold }
    var isActive: Bool { listingStatus == .active }

    func withStatus(_ status: String) -> Listing {
        Listing(
            id: id,
            sellerId: sellerId,
            sellerDisplayName: sellerDisplayName,
            categoryId: categoryId,
            categorySlug: categorySlug,
            title: title,
            description: description,
            priceCents: priceCents,
            currency: currency,
            condition: condition,
            year: year,
            make: make,
            model: model,
            hoursOrMiles: hoursOrMiles,
            hoursOrMilesUnit: hoursOrMilesUnit,
            city: city,
            region: region,
            country: country,
            latitude: latitude,
            longitude: longitude,
            status: status,
            createdAt: createdAt,
            updatedAt: updatedAt,
            distanceMiles: distanceMiles,
            imageURLs: imageURLs
        )
    }
}
