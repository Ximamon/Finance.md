import Foundation

public enum FinanceMarkdownWriter {
    public static func monthDocument(month: String, transactions: [Transaction], currency: String = "EUR") -> String {
        let title = FinanceCalendar.monthDisplayName(month)
        let body = transactions
            .sorted { lhs, rhs in
                if lhs.date == rhs.date { return lhs.name < rhs.name }
                return lhs.date < rhs.date
            }
            .map(transactionBlock)
            .joined(separator: "\n\n")

        return """
        ---
        type: finance-month
        month: \(month)
        currency: \(currency)
        ---

        # \(title)

        \(body)
        """.trimmedMarkdownDocument()
    }

    public static func budgetsDocument(month: String, budgets: [Budget], currency: String = "EUR") -> String {
        let title = FinanceCalendar.monthDisplayName(month)
        let body = budgets
            .filter { $0.month == month }
            .sorted { $0.category < $1.category }
            .map(budgetBlock)
            .joined(separator: "\n\n")

        return """
        ---
        type: monthly-budget
        month: \(month)
        currency: \(currency)
        ---

        # Presupuestos - \(title)

        \(body)
        """.trimmedMarkdownDocument()
    }

    public static func debtsDocument(debts: [Debt], currency: String = "EUR") -> String {
        let body = debts
            .sorted { lhs, rhs in
                if lhs.paid == rhs.paid { return lhs.created > rhs.created }
                return !lhs.paid && rhs.paid
            }
            .map(debtBlock)
            .joined(separator: "\n\n")

        return """
        ---
        type: debts
        currency: \(currency)
        ---

        # Deudas

        \(body)
        """.trimmedMarkdownDocument()
    }

    public static func accountsDocument(accounts: [Account], currency: String = "EUR") -> String {
        let body = accounts
            .sorted { $0.name < $1.name }
            .map(accountBlock)
            .joined(separator: "\n\n")

        return """
        ---
        type: finance-accounts
        currency: \(currency)
        ---

        # Cuentas

        \(body)
        """.trimmedMarkdownDocument()
    }

    public static func categoriesDocument(categories: [Category]) -> String {
        let body = categories
            .sorted { $0.name < $1.name }
            .map(categoryBlock)
            .joined(separator: "\n\n")

        return """
        ---
        type: finance-categories
        ---

        # Categorias

        \(body)
        """.trimmedMarkdownDocument()
    }

    public static func monthlySummaryDocument(month: String, transactions: [Transaction], budgets: [Budget], currency: String = "EUR") -> String {
        let summary = FinanceCalculator.monthlySummary(month: month, transactions: transactions)
        let spending = FinanceCalculator.spendingByCategory(in: month, transactions: transactions)
        let budgetLines = budgets
            .filter { $0.month == month }
            .sorted { $0.category < $1.category }
            .map { budget -> String in
                let spent = spending[budget.category] ?? .zero
                return "- \(budget.category): \(spent.markdownAmountString) / \(budget.limit.markdownAmountString) \(budget.currency)"
            }
            .joined(separator: "\n")

        return """
        ---
        type: monthly-summary
        month: \(month)
        currency: \(currency)
        ---

        # Resumen - \(FinanceCalendar.monthDisplayName(month))

        - Ingresos: \(summary.income.markdownAmountString) \(currency)
        - Gastos: \(summary.expenses.markdownAmountString) \(currency)
        - Balance: \(summary.balance.markdownAmountString) \(currency)

        ## Presupuestos

        \(budgetLines.isEmpty ? "- Sin presupuestos" : budgetLines)
        """.trimmedMarkdownDocument()
    }

    public static func transactionBlock(_ transaction: Transaction) -> String {
        let signedAmount: Decimal = transaction.type == .income ? transaction.amount.absoluteValue : -transaction.amount.absoluteValue
        return """
        ```transaction
        id: \(transaction.id)
        date: \(FinanceCalendar.dateString(transaction.date))
        name: \(sanitize(transaction.name))
        amount: \(signedAmount.markdownAmountString)
        type: \(transaction.type.rawValue)
        account: \(sanitize(transaction.account))
        category: \(sanitize(transaction.category))
        payment_method: \(transaction.paymentMethod.markdownValue)
        paid: \(transaction.paid ? "true" : "false")
        note: \(sanitize(transaction.note ?? ""))
        ```
        """
    }

    public static func budgetBlock(_ budget: Budget) -> String {
        """
        ```budget
        id: \(budget.id)
        category: \(sanitize(budget.category))
        limit: \(budget.limit.absoluteValue.markdownAmountString)
        currency: \(budget.currency)
        ```
        """
    }

    public static func debtBlock(_ debt: Debt) -> String {
        """
        ```debt
        id: \(debt.id)
        name: \(sanitize(debt.name))
        person: \(sanitize(debt.person ?? ""))
        amount: \(debt.amount.absoluteValue.markdownAmountString)
        direction: \(debt.direction.markdownValue)
        created: \(FinanceCalendar.dateString(debt.created))
        due: \(debt.due.map(FinanceCalendar.dateString) ?? "")
        paid: \(debt.paid ? "true" : "false")
        note: \(sanitize(debt.note ?? ""))
        ```
        """
    }

    public static func accountBlock(_ account: Account) -> String {
        """
        ```account
        id: \(account.id)
        name: \(sanitize(account.name))
        type: \(account.type.rawValue)
        initial_balance: \(account.initialBalance.markdownAmountString)
        currency: \(account.currency)
        ```
        """
    }

    public static func categoryBlock(_ category: Category) -> String {
        """
        ```category
        id: \(category.id)
        name: \(sanitize(category.name))
        icon: \(sanitize(category.icon ?? ""))
        color: \(sanitize(category.color ?? ""))
        ```
        """
    }

    private static func sanitize(_ value: String) -> String {
        value.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

public extension PaymentMethod {
    var markdownValue: String {
        switch self {
        case .cash:
            return "cash"
        case .card:
            return "card"
        case .bankTransfer:
            return "bank_transfer"
        case .bizum:
            return "bizum"
        case .other:
            return "other"
        }
    }

    var displayName: String {
        switch self {
        case .cash:
            return "Efectivo"
        case .card:
            return "Tarjeta"
        case .bankTransfer:
            return "Transferencia"
        case .bizum:
            return "Bizum"
        case .other:
            return "Otro"
        }
    }
}

public extension TransactionType {
    var displayName: String {
        switch self {
        case .income:
            return "Ingreso"
        case .expense:
            return "Gasto"
        }
    }
}

public extension AccountType {
    var displayName: String {
        switch self {
        case .cash:
            return "Efectivo"
        case .card:
            return "Tarjeta"
        case .bank:
            return "Banco"
        case .savings:
            return "Ahorro"
        case .debt:
            return "Deuda"
        case .other:
            return "Otro"
        }
    }
}

public extension DebtDirection {
    var markdownValue: String {
        switch self {
        case .iOweThem:
            return "i_owe_them"
        case .theyOweMe:
            return "they_owe_me"
        }
    }

    var displayName: String {
        switch self {
        case .iOweThem:
            return "Debo"
        case .theyOweMe:
            return "Me deben"
        }
    }
}

private extension String {
    func trimmedMarkdownDocument() -> String {
        trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
    }
}

