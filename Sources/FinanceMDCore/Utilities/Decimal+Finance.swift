import Foundation

public extension Decimal {
    var absoluteValue: Decimal {
        self < 0 ? -self : self
    }

    var markdownAmountString: String {
        FinanceNumberFormatters.markdown.string(from: NSDecimalNumber(decimal: self)) ?? "\(self)"
    }

    func currencyString(currencyCode: String = "EUR") -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        formatter.locale = Locale.current
        return formatter.string(from: NSDecimalNumber(decimal: self)) ?? "\(self) \(currencyCode)"
    }

    static func parseFinanceAmount(_ value: String) -> Decimal? {
        Decimal(string: value.replacingOccurrences(of: ",", with: "."), locale: Locale(identifier: "en_US_POSIX"))
    }
}

enum FinanceNumberFormatters {
    static let markdown: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        return formatter
    }()
}

