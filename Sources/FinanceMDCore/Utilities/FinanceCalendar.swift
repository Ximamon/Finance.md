import Foundation

public enum FinanceCalendar {
    public static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "es_ES")
        calendar.timeZone = TimeZone.current
        return calendar
    }

    public static func parseDate(_ value: String) -> Date? {
        dateFormatter.date(from: value.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    public static func dateString(_ date: Date) -> String {
        dateFormatter.string(from: date)
    }

    public static func currentMonth(now: Date = Date()) -> String {
        monthKey(for: now)
    }

    public static func monthKey(for date: Date) -> String {
        monthFormatter.string(from: date)
    }

    public static func dateInMonth(_ month: String, day: Int = 1) -> Date {
        let parts = month.split(separator: "-").compactMap { Int($0) }
        var components = DateComponents()
        components.calendar = calendar
        components.year = parts.first ?? calendar.component(.year, from: Date())
        components.month = parts.dropFirst().first ?? calendar.component(.month, from: Date())
        components.day = day
        return calendar.date(from: components) ?? Date()
    }

    public static func monthDisplayName(_ month: String) -> String {
        let date = dateInMonth(month)
        return titleMonthFormatter.string(from: date).capitalized(with: Locale(identifier: "es_ES"))
    }

    public static func monthFileName(_ month: String) -> String {
        let date = dateInMonth(month)
        let number = twoDigitMonthFormatter.string(from: date)
        let name = lowercaseMonthFormatter.string(from: date)
        return "\(number)-\(name).md"
    }

    public static func availableMonthKeys(from transactions: [Transaction], budgets: [Budget] = []) -> [String] {
        let transactionMonths = transactions.map { monthKey(for: $0.date) }
        let budgetMonths = budgets.map(\.month)
        return Array(Set(transactionMonths + budgetMonths + [currentMonth()])).sorted(by: >)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let monthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "yyyy-MM"
        return formatter
    }()

    private static let twoDigitMonthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "MM"
        return formatter
    }()

    private static let lowercaseMonthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "es_ES")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "LLLL"
        return formatter
    }()

    private static let titleMonthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "es_ES")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "LLLL yyyy"
        return formatter
    }()
}

