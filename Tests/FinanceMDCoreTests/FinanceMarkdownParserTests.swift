import XCTest
@testable import FinanceMDCore

final class FinanceMarkdownParserTests: XCTestCase {
    func testParsesValidTransactionBlock() throws {
        let result = FinanceMarkdownParser.parseTransactions(from: Fixtures.singleTransaction)

        XCTAssertTrue(result.issues.isEmpty)
        XCTAssertEqual(result.values.count, 1)
        XCTAssertEqual(result.values[0].id, "tx_20260103_mercadona")
        XCTAssertEqual(result.values[0].type, .expense)
        XCTAssertEqual(result.values[0].paymentMethod, .card)
        XCTAssertEqual(result.values[0].amount, Decimal(string: "-34.75"))
    }

    func testParsesMultipleTransactionsFromMonthFile() throws {
        let result = FinanceMarkdownParser.parseTransactions(from: Fixtures.monthFile)

        XCTAssertTrue(result.issues.isEmpty)
        XCTAssertEqual(result.values.count, 3)
        XCTAssertEqual(result.values.map(\.id), ["tx_1", "tx_2", "tx_3"])
    }

    func testSerializesTransactionsToMarkdown() throws {
        let date = try XCTUnwrap(FinanceCalendar.parseDate("2026-01-03"))
        let transaction = Transaction(
            id: "tx_20260103_mercadona",
            date: date,
            name: "Mercadona",
            amount: 34.75,
            type: .expense,
            account: "tarjeta",
            category: "comida",
            paymentMethod: .card,
            paid: true
        )

        let markdown = FinanceMarkdownWriter.monthDocument(month: "2026-01", transactions: [transaction])

        XCTAssertTrue(markdown.contains("```transaction"))
        XCTAssertTrue(markdown.contains("amount: -34.75"))
        XCTAssertTrue(markdown.contains("payment_method: card"))
    }

    func testParsesDebts() throws {
        let result = FinanceMarkdownParser.parseDebts(from: Fixtures.debtsFile)

        XCTAssertTrue(result.issues.isEmpty)
        XCTAssertEqual(result.values.count, 2)
        XCTAssertEqual(result.values[0].direction, .theyOweMe)
        XCTAssertFalse(result.values[0].paid)
        XCTAssertEqual(result.values[1].direction, .iOweThem)
        XCTAssertTrue(result.values[1].paid)
    }

    func testParsesAccounts() throws {
        let accounts = FinanceMarkdownParser.parseAccounts(from: Fixtures.accountsFile)

        XCTAssertTrue(accounts.issues.isEmpty)
        XCTAssertEqual(accounts.values.count, 2)
        XCTAssertEqual(accounts.values[0].type, .cash)
    }

    func testParsesCategories() throws {
        let categories = FinanceMarkdownParser.parseCategories(from: Fixtures.categoriesFile)

        XCTAssertTrue(categories.issues.isEmpty)
        XCTAssertEqual(categories.values.count, 2)
        XCTAssertEqual(categories.values[1].icon, "book")
    }
}

final class FinanceCalculatorTests: XCTestCase {
    func testCalculatesMonthlyIncome() throws {
        let transactions = try Fixtures.transactionsForCalculations()

        XCTAssertEqual(FinanceCalculator.income(in: "2026-01", transactions: transactions), 850)
    }

    func testCalculatesMonthlyExpenses() throws {
        let transactions = try Fixtures.transactionsForCalculations()

        XCTAssertEqual(FinanceCalculator.expenses(in: "2026-01", transactions: transactions), 52.75)
    }

    func testCalculatesMonthlyBalance() throws {
        let transactions = try Fixtures.transactionsForCalculations()

        XCTAssertEqual(FinanceCalculator.balance(in: "2026-01", transactions: transactions), 797.25)
    }

    func testSpendingByCategory() throws {
        let transactions = try Fixtures.transactionsForCalculations()
        let spending = FinanceCalculator.spendingByCategory(in: "2026-01", transactions: transactions)

        XCTAssertEqual(spending["comida"], 34.75)
        XCTAssertEqual(spending["libros"], 18)
    }

    func testBudgetProgress() throws {
        let transactions = try Fixtures.transactionsForCalculations()
        let budget = Budget(id: "budget_202601_comida", month: "2026-01", category: "comida", limit: 30, currency: "EUR")

        let progress = FinanceCalculator.budgetProgress(for: budget, transactions: transactions)

        XCTAssertEqual(progress.spent, 34.75)
        XCTAssertTrue(progress.isExceeded)
        XCTAssertGreaterThan(progress.fraction, 1)
    }
}

private enum Fixtures {
    static let singleTransaction = """
    ```transaction
    id: tx_20260103_mercadona
    date: 2026-01-03
    name: Mercadona
    amount: -34.75
    type: expense
    account: tarjeta
    category: comida
    payment_method: card
    paid: true
    note:
    ```
    """

    static let monthFile = """
    ---
    type: finance-month
    month: 2026-01
    currency: EUR
    ---

    # Enero 2026

    ```transaction
    id: tx_1
    date: 2026-01-03
    name: Compra
    amount: -10.00
    type: expense
    account: tarjeta
    category: comida
    payment_method: card
    paid: true
    note:
    ```

    ```unknown
    ignored: true
    ```

    ```transaction
    id: tx_2
    date: 2026-01-04
    name: Libro
    amount: -18.00
    type: expense
    account: tarjeta
    category: libros
    payment_method: card
    paid: true
    note:
    ```

    ```transaction
    id: tx_3
    date: 2026-01-05
    name: Salario
    amount: 850.00
    type: income
    account: banco
    category: salario
    payment_method: bank_transfer
    paid: true
    note:
    ```
    """

    static let debtsFile = """
    ---
    type: debts
    currency: EUR
    ---

    ```debt
    id: debt_001
    name: Cena con Marcos
    person: Marcos
    amount: 18.50
    direction: they_owe_me
    created: 2026-01-04
    due:
    paid: false
    note:
    ```

    ```debt
    id: debt_002
    name: Uber con Ana
    person: Ana
    amount: 12.00
    direction: i_owe_them
    created: 2026-01-05
    due: 2026-01-15
    paid: true
    note: Pagado por Bizum
    ```
    """

    static let accountsFile = """
    ---
    type: finance-accounts
    currency: EUR
    ---

    ```account
    id: efectivo
    name: Efectivo
    type: cash
    initial_balance: 0.00
    currency: EUR
    ```

    ```account
    id: tarjeta
    name: Tarjeta
    type: card
    initial_balance: 0.00
    currency: EUR
    ```
    """

    static let categoriesFile = """
    ---
    type: finance-categories
    ---

    ```category
    id: comida
    name: Comida
    icon: cart
    color: green
    ```

    ```category
    id: libros
    name: Libros
    icon: book
    color: pink
    ```
    """

    static func transactionsForCalculations() throws -> [Transaction] {
        [
            Transaction(id: "tx_1", date: try XCTUnwrap(FinanceCalendar.parseDate("2026-01-03")), name: "Mercadona", amount: -34.75, type: .expense, account: "tarjeta", category: "comida", paymentMethod: .card, paid: true),
            Transaction(id: "tx_2", date: try XCTUnwrap(FinanceCalendar.parseDate("2026-01-03")), name: "Libros", amount: -18, type: .expense, account: "tarjeta", category: "libros", paymentMethod: .card, paid: true),
            Transaction(id: "tx_3", date: try XCTUnwrap(FinanceCalendar.parseDate("2026-01-05")), name: "Salario", amount: 850, type: .income, account: "banco", category: "salario", paymentMethod: .bankTransfer, paid: true)
        ]
    }
}
