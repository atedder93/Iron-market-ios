import Foundation

enum PriceFormatter {
    static func usd(fromCents cents: Int64) -> String {
        let dollars = Decimal(cents) / 100
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.locale = Locale(identifier: "en_US")
        formatter.maximumFractionDigits = cents % 100 == 0 ? 0 : 2
        formatter.minimumFractionDigits = cents % 100 == 0 ? 0 : 2
        return formatter.string(from: dollars as NSDecimalNumber) ?? "$0"
    }
}
