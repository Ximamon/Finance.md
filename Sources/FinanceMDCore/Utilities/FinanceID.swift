import Foundation

public enum FinanceID {
    public static func slug(_ value: String) -> String {
        let folded = value.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es_ES"))
        let allowed = CharacterSet.alphanumerics
        let scalars = folded.unicodeScalars.map { scalar -> Character in
            allowed.contains(scalar) ? Character(scalar) : "_"
        }
        return String(scalars)
            .split(separator: "_")
            .joined(separator: "_")
            .lowercased()
    }

    public static func transactionID(date: Date, name: String) -> String {
        "tx_\(FinanceCalendar.dateString(date).replacingOccurrences(of: "-", with: ""))_\(slug(name))_\(shortToken())"
    }

    public static func budgetID(month: String, category: String) -> String {
        "budget_\(month.replacingOccurrences(of: "-", with: ""))_\(slug(category))"
    }

    public static func debtID(name: String) -> String {
        "debt_\(slug(name))_\(shortToken())"
    }

    private static func shortToken() -> String {
        String(UUID().uuidString.prefix(8)).lowercased()
    }
}

