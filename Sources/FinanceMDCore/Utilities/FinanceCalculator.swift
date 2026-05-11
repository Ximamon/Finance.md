import Foundation

public struct MonthlySummary: Hashable {
    public var month: String
    public var income: Decimal
    public var expenses: Decimal
    public var balance: Decimal

    public init(month: String, income: Decimal, expenses: Decimal, balance: Decimal) {
        self.month = month
        self.income = income
        self.expenses = expenses
        self.balance = balance
    }
}

public struct AnnualSummary: Hashable {
    public var year: Int
    public var income: Decimal
    public var expenses: Decimal
    public var balance: Decimal
}

public struct BudgetProgress: Identifiable, Hashable {
    public var id: String { budget.id }
    public var budget: Budget
    public var spent: Decimal
    public var remaining: Decimal
    public var fraction: Double
    public var isExceeded: Bool
}

public enum FinanceCalculator {
    public static func signedAmount(for transaction: Transaction) -> Decimal {
        switch transaction.type {
        case .income:
            return transaction.amount.absoluteValue
        case .expense:
            return -transaction.amount.absoluteValue
        }
    }

    public static func transactions(in month: String, from transactions: [Transaction]) -> [Transaction] {
        transactions
            .filter { FinanceCalendar.monthKey(for: $0.date) == month }
            .sorted { $0.date > $1.date }
    }

    public static func income(in month: String, transactions: [Transaction]) -> Decimal {
        Self.transactions(in: month, from: transactions)
            .filter { $0.type == .income }
            .reduce(Decimal.zero) { $0 + $1.amount.absoluteValue }
    }

    public static func expenses(in month: String, transactions: [Transaction]) -> Decimal {
        Self.transactions(in: month, from: transactions)
            .filter { $0.type == .expense }
            .reduce(Decimal.zero) { $0 + $1.amount.absoluteValue }
    }

    public static func balance(in month: String, transactions: [Transaction]) -> Decimal {
        income(in: month, transactions: transactions) - expenses(in: month, transactions: transactions)
    }

    public static func monthlySummary(month: String, transactions: [Transaction]) -> MonthlySummary {
        let income = income(in: month, transactions: transactions)
        let expenses = expenses(in: month, transactions: transactions)
        return MonthlySummary(month: month, income: income, expenses: expenses, balance: income - expenses)
    }

    public static func annualSummary(year: Int, transactions: [Transaction]) -> AnnualSummary {
        let filtered = transactions.filter { FinanceCalendar.calendar.component(.year, from: $0.date) == year }
        let income = filtered.filter { $0.type == .income }.reduce(Decimal.zero) { $0 + $1.amount.absoluteValue }
        let expenses = filtered.filter { $0.type == .expense }.reduce(Decimal.zero) { $0 + $1.amount.absoluteValue }
        return AnnualSummary(year: year, income: income, expenses: expenses, balance: income - expenses)
    }

    public static func spendingByCategory(in month: String, transactions: [Transaction]) -> [String: Decimal] {
        Self.transactions(in: month, from: transactions)
            .filter { $0.type == .expense }
            .reduce(into: [String: Decimal]()) { result, transaction in
                result[transaction.category, default: Decimal.zero] += transaction.amount.absoluteValue
            }
    }

    public static func budgetProgress(for budget: Budget, transactions: [Transaction]) -> BudgetProgress {
        let spent = spendingByCategory(in: budget.month, transactions: transactions)[budget.category] ?? .zero
        let remaining = budget.limit - spent
        let limit = NSDecimalNumber(decimal: budget.limit).doubleValue
        let spentDouble = NSDecimalNumber(decimal: spent).doubleValue
        let fraction = limit <= 0 ? 0 : spentDouble / limit
        return BudgetProgress(
            budget: budget,
            spent: spent,
            remaining: remaining,
            fraction: fraction,
            isExceeded: spent > budget.limit
        )
    }

    public static func estimatedTotalBalance(accounts: [Account], transactions: [Transaction]) -> Decimal {
        let initial = accounts.reduce(Decimal.zero) { $0 + $1.initialBalance }
        let movement = transactions.reduce(Decimal.zero) { $0 + signedAmount(for: $1) }
        return initial + movement
    }
}
