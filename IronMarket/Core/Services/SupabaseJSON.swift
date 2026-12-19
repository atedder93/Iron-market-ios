import Foundation

enum SupabaseJSON {
    static let decoder: JSONDecoder = {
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

    static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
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

enum APIError: LocalizedError, Equatable {
    case invalidResponse
    case httpStatus(Int, String)
    case decoding
    case unauthenticated
    case message(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "The server returned an unexpected response."
        case .httpStatus(_, let body):
            return Self.readableMessage(from: body) ?? "The request failed. Please try again."
        case .decoding:
            return "Could not read the server response."
        case .unauthenticated:
            return "Sign in to continue."
        case .message(let text):
            return text
        }
    }

    static func readableMessage(from body: String) -> String? {
        guard let data = body.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }

        let candidates = [
            json["msg"] as? String,
            json["message"] as? String,
            json["error_description"] as? String,
            json["error"] as? String,
            json["hint"] as? String
        ]
        return candidates.compactMap { $0?.nilIfBlank }.first
    }
}
