import Foundation

struct UserProfile: Equatable, Hashable, Codable, Sendable, Identifiable {
    let id: UUID
    var displayName: String
    var avatarURL: String?
    var phone: String?
    var city: String?
    var region: String?
    var createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case avatarURL = "avatar_url"
        case phone, city, region
        case createdAt = "created_at"
    }

    var locationLabel: String? {
        switch (city?.nilIfBlank, region?.nilIfBlank) {
        case let (city?, region?):
            return "\(city), \(region)"
        case let (city?, nil):
            return city
        case let (nil, region?):
            return region
        default:
            return nil
        }
    }
}

struct ProfileUpdate: Encodable, Sendable {
    var displayName: String
    var phone: String?
    var city: String?
    var region: String?

    enum CodingKeys: String, CodingKey {
        case displayName = "display_name"
        case phone, city, region
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(displayName, forKey: .displayName)
        try container.encode(phone?.nilIfBlank, forKey: .phone)
        try container.encode(city?.nilIfBlank, forKey: .city)
        try container.encode(region?.nilIfBlank, forKey: .region)
    }
}

extension String {
    var nilIfBlank: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
