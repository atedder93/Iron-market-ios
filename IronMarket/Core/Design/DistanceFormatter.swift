import Foundation

enum DistanceFormatter {
    static func miles(_ value: Double) -> String {
        if value < 0.1 {
            return "Nearby"
        }
        if value < 10 {
            return String(format: "%.1f mi", value)
        }
        return "\(Int(value.rounded())) mi"
    }
}
