import Foundation

struct SupabaseConfig: Equatable, Sendable {
    let url: URL
    let publishableKey: String

    var isConfigured: Bool {
        !publishableKey.isEmpty
    }

    static func load(
        bundle: Bundle = .main,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> SupabaseConfig? {
        let urlString = firstNonEmpty(
            environment["SUPABASE_URL"],
            bundle.object(forInfoDictionaryKey: "SUPABASE_URL") as? String
        )
        let key = firstNonEmpty(
            environment["SUPABASE_PUBLISHABLE_KEY"],
            bundle.object(forInfoDictionaryKey: "SUPABASE_PUBLISHABLE_KEY") as? String
        )

        guard
            let urlString,
            let key,
            let url = URL(string: urlString),
            url.scheme == "https" || url.scheme == "http"
        else {
            return nil
        }

        return SupabaseConfig(url: url, publishableKey: key)
    }

    private static func firstNonEmpty(_ values: String?...) -> String? {
        for value in values {
            let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !trimmed.isEmpty, !trimmed.hasPrefix("$(") {
                return trimmed
            }
        }
        return nil
    }
}
