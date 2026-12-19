import Foundation

protocol AuthTokenProviding: Sendable {
    var currentUserId: UUID? { get async }
    func validAccessToken() async throws -> String
}

struct SupabaseAPIClient: Sendable {
    let config: SupabaseConfig
    var session: URLSession = .shared

    func restURL(_ path: String, queryItems: [URLQueryItem] = []) -> URL {
        var components = URLComponents(url: config.url.appending(path: path), resolvingAgainstBaseURL: false)!
        if !queryItems.isEmpty {
            components.queryItems = queryItems
        }
        return components.url!
    }

    func authURL(_ path: String, queryItems: [URLQueryItem] = []) -> URL {
        var components = URLComponents(url: config.url.appending(path: path), resolvingAgainstBaseURL: false)!
        if !queryItems.isEmpty {
            components.queryItems = queryItems
        }
        return components.url!
    }

    func publicRequest(url: URL, method: String) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        applyCommonHeaders(&request, bearer: config.publishableKey)
        return request
    }

    func authenticatedRequest(url: URL, method: String, accessToken: String) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        applyCommonHeaders(&request, bearer: accessToken)
        return request
    }

    func send<T: Decodable>(_ request: URLRequest) async throws -> T {
        let data = try await sendData(request)
        if T.self == EmptyResponse.self {
            return EmptyResponse() as! T
        }
        do {
            return try SupabaseJSON.decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decoding
        }
    }

    func sendData(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw APIError.httpStatus(http.statusCode, body)
        }
        return data
    }

    private func applyCommonHeaders(_ request: inout URLRequest, bearer: String) {
        request.setValue(config.publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(bearer)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("return=representation", forHTTPHeaderField: "Prefer")
    }
}

struct EmptyResponse: Decodable, Sendable {
    init() {}
}
