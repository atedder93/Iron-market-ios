import Foundation

protocol ProfileRepository: Sendable {
    func fetchProfile(id: UUID) async throws -> UserProfile?
    func fetchProfiles(ids: [UUID]) async throws -> [UserProfile]
    func updateProfile(id: UUID, update: ProfileUpdate) async throws -> UserProfile
}

struct SupabaseProfileRepository: ProfileRepository {
    let client: SupabaseAPIClient
    let tokens: any AuthTokenProviding

    func fetchProfile(id: UUID) async throws -> UserProfile? {
        let profiles = try await fetchProfiles(ids: [id])
        return profiles.first
    }

    func fetchProfiles(ids: [UUID]) async throws -> [UserProfile] {
        let unique = Array(Set(ids))
        guard !unique.isEmpty else { return [] }
        let list = unique.map { $0.uuidString.lowercased() }.joined(separator: ",")
        let url = client.restURL("rest/v1/profiles", queryItems: [
            URLQueryItem(name: "select", value: "id,display_name,avatar_url,phone,city,region,created_at"),
            URLQueryItem(name: "id", value: "in.(\(list))")
        ])
        let request = client.publicRequest(url: url, method: "GET")
        return try await client.send(request)
    }

    func updateProfile(id: UUID, update: ProfileUpdate) async throws -> UserProfile {
        let token = try await tokens.validAccessToken()
        let url = client.restURL("rest/v1/profiles", queryItems: [
            URLQueryItem(name: "id", value: "eq.\(id.uuidString.lowercased())"),
            URLQueryItem(name: "select", value: "id,display_name,avatar_url,phone,city,region,created_at")
        ])
        var request = client.authenticatedRequest(url: url, method: "PATCH", accessToken: token)
        request.httpBody = try SupabaseJSON.encoder.encode(update)
        let profiles: [UserProfile] = try await client.send(request)
        guard let profile = profiles.first else {
            throw APIError.message("Could not save your profile.")
        }
        return profile
    }
}

final class MockProfileRepository: ProfileRepository, @unchecked Sendable {
    var profiles: [UUID: UserProfile]
    var updateError: Error?

    init(profiles: [UserProfile] = []) {
        self.profiles = Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, $0) })
    }

    func fetchProfile(id: UUID) async throws -> UserProfile? {
        profiles[id]
    }

    func fetchProfiles(ids: [UUID]) async throws -> [UserProfile] {
        ids.compactMap { profiles[$0] }
    }

    func updateProfile(id: UUID, update: ProfileUpdate) async throws -> UserProfile {
        if let updateError { throw updateError }
        var profile = profiles[id] ?? UserProfile(
            id: id,
            displayName: update.displayName,
            avatarURL: nil,
            phone: nil,
            city: nil,
            region: nil,
            createdAt: .now
        )
        profile.displayName = update.displayName
        profile.phone = update.phone?.nilIfBlank
        profile.city = update.city?.nilIfBlank
        profile.region = update.region?.nilIfBlank
        profiles[id] = profile
        return profile
    }
}
