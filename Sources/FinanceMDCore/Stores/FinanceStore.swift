import Combine
import Foundation

public final class FinanceStore: ObservableObject {
    @Published public private(set) var rootURL: URL?
    @Published public private(set) var transactions: [Transaction] = []
    @Published public private(set) var accounts: [Account] = []
    @Published public private(set) var categories: [Category] = []
    @Published public private(set) var budgets: [Budget] = []
    @Published public private(set) var debts: [Debt] = []
    @Published public private(set) var parseIssues: [ParseIssue] = []
    @Published public var selectedMonth: String = FinanceCalendar.currentMonth()

    public var currency: String = "EUR"

    private let fileManager: FileManager
    private let defaultsKey = "FinanceMD.folderPath"

    public init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
        if let path = UserDefaults.standard.string(forKey: defaultsKey), !path.isEmpty {
            rootURL = URL(fileURLWithPath: path)
        }
    }

    public var hasFolder: Bool {
        rootURL != nil
    }

    public var availableMonths: [String] {
        FinanceCalendar.availableMonthKeys(from: transactions, budgets: budgets)
    }

    public var sortedTransactions: [Transaction] {
        transactions.sorted {
            if $0.date == $1.date { return $0.name < $1.name }
            return $0.date > $1.date
        }
    }

    public func loadLastFolderIfAvailable() throws {
        guard let rootURL else { return }
        try loadFolder(rootURL)
    }

    public func loadFolder(_ url: URL) throws {
        rootURL = url
        UserDefaults.standard.set(url.path, forKey: defaultsKey)

        if try isEffectivelyEmptyDirectory(url) {
            try createInitialStructure(at: url, includeExamples: true, overwriteExistingFiles: false)
        } else {
            try ensureBaseStructure(at: url)
        }

        try reload()
    }

    public func createInitialStructure(includeExamples: Bool = true) throws {
        guard let rootURL else { return }
        try createInitialStructure(at: rootURL, includeExamples: includeExamples, overwriteExistingFiles: false)
        try reload()
    }

    public func createInitialStructure(at url: URL, includeExamples: Bool = true, overwriteExistingFiles: Bool = false) throws {
        try ensureBaseStructure(at: url)
        if includeExamples {
            let sample = SampleFinanceData.make(month: FinanceCalendar.currentMonth())
            try writeIfNeeded(FinanceMarkdownWriter.accountsDocument(accounts: sample.accounts, currency: currency), to: accountsURL(root: url), overwrite: overwriteExistingFiles)
            try writeIfNeeded(FinanceMarkdownWriter.categoriesDocument(categories: sample.categories), to: categoriesURL(root: url), overwrite: overwriteExistingFiles)
            try writeIfNeeded(FinanceMarkdownWriter.debtsDocument(debts: sample.debts, currency: currency), to: debtsURL(root: url), overwrite: overwriteExistingFiles)
            try writeIfNeeded(FinanceMarkdownWriter.budgetsDocument(month: sample.month, budgets: sample.budgets, currency: currency), to: budgetURL(root: url, month: sample.month), overwrite: overwriteExistingFiles)
            try writeIfNeeded(FinanceMarkdownWriter.monthDocument(month: sample.month, transactions: sample.transactions, currency: currency), to: monthURL(root: url, month: sample.month), overwrite: overwriteExistingFiles)
            try writeIfNeeded(FinanceMarkdownWriter.monthlySummaryDocument(month: sample.month, transactions: sample.transactions, budgets: sample.budgets, currency: currency), to: summaryURL(root: url, month: sample.month), overwrite: overwriteExistingFiles)
        }
    }

    public func reload() throws {
        guard let rootURL else { return }
        var issues: [ParseIssue] = []

        let parsedAccounts = parseFile(at: accountsURL(root: rootURL), parser: FinanceMarkdownParser.parseAccounts)
        accounts = parsedAccounts.values
        issues.append(contentsOf: parsedAccounts.issues)

        let parsedCategories = parseFile(at: categoriesURL(root: rootURL), parser: FinanceMarkdownParser.parseCategories)
        categories = parsedCategories.values
        issues.append(contentsOf: parsedCategories.issues)

        let parsedDebts = parseFile(at: debtsURL(root: rootURL), parser: FinanceMarkdownParser.parseDebts)
        debts = parsedDebts.values
        issues.append(contentsOf: parsedDebts.issues)

        let parsedBudgets = try parseMarkdownFiles(in: rootURL.appendingPathComponent("budgets"), parser: FinanceMarkdownParser.parseBudgets)
        budgets = parsedBudgets.values.sorted { $0.month == $1.month ? $0.category < $1.category : $0.month > $1.month }
        issues.append(contentsOf: parsedBudgets.issues)

        let parsedTransactions = try parseTransactionFiles(root: rootURL)
        transactions = parsedTransactions.values.sorted { $0.date > $1.date }
        issues.append(contentsOf: parsedTransactions.issues)

        parseIssues = issues
    }

    public func addTransaction(_ transaction: Transaction) throws {
        transactions.append(transaction)
        sortTransactions()
        try saveTransactions(months: [FinanceCalendar.monthKey(for: transaction.date)])
    }

    public func updateTransaction(_ transaction: Transaction, originalMonth: String? = nil) throws {
        guard let index = transactions.firstIndex(where: { $0.id == transaction.id }) else {
            try addTransaction(transaction)
            return
        }
        let previousMonth = FinanceCalendar.monthKey(for: transactions[index].date)
        transactions[index] = transaction
        sortTransactions()
        try saveTransactions(months: Array(Set([previousMonth, originalMonth, FinanceCalendar.monthKey(for: transaction.date)].compactMap { $0 })))
    }

    public func deleteTransaction(id: String) throws {
        guard let transaction = transactions.first(where: { $0.id == id }) else { return }
        transactions.removeAll { $0.id == id }
        try saveTransactions(months: [FinanceCalendar.monthKey(for: transaction.date)])
    }

    public func upsertBudget(_ budget: Budget) throws {
        if let index = budgets.firstIndex(where: { $0.id == budget.id }) {
            budgets[index] = budget
        } else {
            budgets.append(budget)
        }
        budgets.sort { $0.month == $1.month ? $0.category < $1.category : $0.month > $1.month }
        try saveBudgets(month: budget.month)
    }

    public func deleteBudget(id: String) throws {
        guard let budget = budgets.first(where: { $0.id == id }) else { return }
        budgets.removeAll { $0.id == id }
        try saveBudgets(month: budget.month)
    }

    public func upsertDebt(_ debt: Debt) throws {
        if let index = debts.firstIndex(where: { $0.id == debt.id }) {
            debts[index] = debt
        } else {
            debts.append(debt)
        }
        try saveDebts()
    }

    public func toggleDebtPaid(_ debt: Debt) throws {
        var updated = debt
        updated.paid.toggle()
        try upsertDebt(updated)
    }

    public func deleteDebt(id: String) throws {
        debts.removeAll { $0.id == id }
        try saveDebts()
    }

    public func upsertAccount(_ account: Account) throws {
        if let index = accounts.firstIndex(where: { $0.id == account.id }) {
            accounts[index] = account
        } else {
            accounts.append(account)
        }
        try saveAccounts()
    }

    public func deleteAccount(id: String) throws {
        accounts.removeAll { $0.id == id }
        try saveAccounts()
    }

    public func upsertCategory(_ category: Category) throws {
        if let index = categories.firstIndex(where: { $0.id == category.id }) {
            categories[index] = category
        } else {
            categories.append(category)
        }
        try saveCategories()
    }

    public func deleteCategory(id: String) throws {
        categories.removeAll { $0.id == id }
        try saveCategories()
    }

    @discardableResult
    public func exportMonthlySummary(month: String) throws -> URL {
        guard let rootURL else { throw FinanceStoreError.missingFolder }
        let url = summaryURL(root: rootURL, month: month)
        let markdown = FinanceMarkdownWriter.monthlySummaryDocument(month: month, transactions: transactions, budgets: budgets, currency: currency)
        try write(markdown, to: url)
        return url
    }

    private func saveTransactions(months: [String]) throws {
        guard let rootURL else { throw FinanceStoreError.missingFolder }
        for month in months {
            let monthTransactions = transactions.filter { FinanceCalendar.monthKey(for: $0.date) == month }
            try write(FinanceMarkdownWriter.monthDocument(month: month, transactions: monthTransactions, currency: currency), to: monthURL(root: rootURL, month: month))
        }
    }

    private func saveBudgets(month: String) throws {
        guard let rootURL else { throw FinanceStoreError.missingFolder }
        try write(FinanceMarkdownWriter.budgetsDocument(month: month, budgets: budgets, currency: currency), to: budgetURL(root: rootURL, month: month))
    }

    private func saveDebts() throws {
        guard let rootURL else { throw FinanceStoreError.missingFolder }
        try write(FinanceMarkdownWriter.debtsDocument(debts: debts, currency: currency), to: debtsURL(root: rootURL))
    }

    private func saveAccounts() throws {
        guard let rootURL else { throw FinanceStoreError.missingFolder }
        try write(FinanceMarkdownWriter.accountsDocument(accounts: accounts, currency: currency), to: accountsURL(root: rootURL))
    }

    private func saveCategories() throws {
        guard let rootURL else { throw FinanceStoreError.missingFolder }
        try write(FinanceMarkdownWriter.categoriesDocument(categories: categories), to: categoriesURL(root: rootURL))
    }

    private func parseFile<Value>(
        at url: URL,
        parser: (String, String?) -> ParseResult<Value>
    ) -> ParseResult<Value> {
        guard fileManager.fileExists(atPath: url.path), let markdown = try? String(contentsOf: url, encoding: .utf8) else {
            return ParseResult()
        }
        return parser(markdown, url.lastPathComponent)
    }

    private func parseMarkdownFiles<Value>(
        in directory: URL,
        parser: (String, String?) -> ParseResult<Value>
    ) throws -> ParseResult<Value> {
        guard fileManager.fileExists(atPath: directory.path) else {
            return ParseResult()
        }

        var result = ParseResult<Value>()
        let files = try fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "md" }

        for file in files {
            let parsed = parseFile(at: file, parser: parser)
            result.values.append(contentsOf: parsed.values)
            result.issues.append(contentsOf: parsed.issues)
        }

        return result
    }

    private func parseTransactionFiles(root: URL) throws -> ParseResult<Transaction> {
        var result = ParseResult<Transaction>()
        let contents = try fileManager.contentsOfDirectory(at: root, includingPropertiesForKeys: [.isDirectoryKey])

        for yearDirectory in contents where isDirectory(yearDirectory) && Int(yearDirectory.lastPathComponent) != nil {
            let files = try fileManager.contentsOfDirectory(at: yearDirectory, includingPropertiesForKeys: nil)
                .filter { $0.pathExtension == "md" }
            for file in files {
                let parsed = parseFile(at: file, parser: FinanceMarkdownParser.parseTransactions)
                result.values.append(contentsOf: parsed.values)
                result.issues.append(contentsOf: parsed.issues)
            }
        }

        return result
    }

    private func sortTransactions() {
        transactions.sort {
            if $0.date == $1.date { return $0.name < $1.name }
            return $0.date > $1.date
        }
    }

    private func ensureBaseStructure(at root: URL) throws {
        try fileManager.createDirectory(at: root, withIntermediateDirectories: true)
        for directory in ["config", "budgets", "debts", "summaries"] {
            try fileManager.createDirectory(at: root.appendingPathComponent(directory), withIntermediateDirectories: true)
        }
        let currentYear = String(FinanceCalendar.calendar.component(.year, from: Date()))
        try fileManager.createDirectory(at: root.appendingPathComponent(currentYear), withIntermediateDirectories: true)
    }

    private func isEffectivelyEmptyDirectory(_ url: URL) throws -> Bool {
        guard fileManager.fileExists(atPath: url.path) else { return true }
        let contents = try fileManager.contentsOfDirectory(atPath: url.path)
        return contents.allSatisfy { $0.hasPrefix(".") }
    }

    private func isDirectory(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
    }

    private func writeIfNeeded(_ markdown: String, to url: URL, overwrite: Bool) throws {
        if overwrite || !fileManager.fileExists(atPath: url.path) {
            try write(markdown, to: url)
        }
    }

    private func write(_ markdown: String, to url: URL) throws {
        try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try markdown.write(to: url, atomically: true, encoding: .utf8)
    }

    private func accountsURL(root: URL) -> URL {
        root.appendingPathComponent("config/accounts.md")
    }

    private func categoriesURL(root: URL) -> URL {
        root.appendingPathComponent("config/categories.md")
    }

    private func debtsURL(root: URL) -> URL {
        root.appendingPathComponent("debts/debts.md")
    }

    private func budgetURL(root: URL, month: String) -> URL {
        root.appendingPathComponent("budgets/\(month).md")
    }

    private func summaryURL(root: URL, month: String) -> URL {
        root.appendingPathComponent("summaries/\(month).md")
    }

    private func monthURL(root: URL, month: String) -> URL {
        let year = String(month.prefix(4))
        return root
            .appendingPathComponent(year)
            .appendingPathComponent(FinanceCalendar.monthFileName(month))
    }
}

public enum FinanceStoreError: LocalizedError {
    case missingFolder

    public var errorDescription: String? {
        switch self {
        case .missingFolder:
            return "No finance folder has been selected."
        }
    }
}

struct SampleFinanceData {
    var month: String
    var accounts: [Account]
    var categories: [Category]
    var transactions: [Transaction]
    var budgets: [Budget]
    var debts: [Debt]

    static func make(month: String) -> SampleFinanceData {
        let date = { (day: Int) in FinanceCalendar.dateInMonth(month, day: day) }
        let accounts = [
            Account(id: "efectivo", name: "Efectivo", type: .cash, initialBalance: 80, currency: "EUR"),
            Account(id: "tarjeta", name: "Tarjeta", type: .card, initialBalance: 0, currency: "EUR"),
            Account(id: "banco", name: "Banco", type: .bank, initialBalance: 1_200, currency: "EUR"),
            Account(id: "ahorro", name: "Ahorro", type: .savings, initialBalance: 2_500, currency: "EUR")
        ]

        let categories = [
            Category(id: "comida", name: "Comida", icon: "cart", color: "green"),
            Category(id: "libros", name: "Libros", icon: "book", color: "pink"),
            Category(id: "cenas", name: "Cenas", icon: "fork.knife", color: "orange"),
            Category(id: "transporte", name: "Transporte", icon: "car", color: "blue"),
            Category(id: "ocio", name: "Ocio", icon: "gamecontroller", color: "purple"),
            Category(id: "salario", name: "Salario", icon: "banknote", color: "mint")
        ]

        let transactions = [
            Transaction(id: "tx_\(month.replacingOccurrences(of: "-", with: ""))_mercadona", date: date(3), name: "Mercadona", amount: 34.75, type: .expense, account: "tarjeta", category: "comida", paymentMethod: .card, paid: true),
            Transaction(id: "tx_\(month.replacingOccurrences(of: "-", with: ""))_libros", date: date(4), name: "Libros", amount: 18, type: .expense, account: "tarjeta", category: "libros", paymentMethod: .card, paid: true),
            Transaction(id: "tx_\(month.replacingOccurrences(of: "-", with: ""))_bizum_cena", date: date(5), name: "Cena", amount: 22.40, type: .expense, account: "banco", category: "cenas", paymentMethod: .bizum, paid: true),
            Transaction(id: "tx_\(month.replacingOccurrences(of: "-", with: ""))_metro", date: date(6), name: "Metro", amount: 9.90, type: .expense, account: "efectivo", category: "transporte", paymentMethod: .cash, paid: true),
            Transaction(id: "tx_\(month.replacingOccurrences(of: "-", with: ""))_salario", date: date(2), name: "Salario", amount: 1_850, type: .income, account: "banco", category: "salario", paymentMethod: .bankTransfer, paid: true)
        ]

        let budgets = [
            Budget(id: FinanceID.budgetID(month: month, category: "comida"), month: month, category: "comida", limit: 250, currency: "EUR"),
            Budget(id: FinanceID.budgetID(month: month, category: "libros"), month: month, category: "libros", limit: 50, currency: "EUR"),
            Budget(id: FinanceID.budgetID(month: month, category: "cenas"), month: month, category: "cenas", limit: 120, currency: "EUR")
        ]

        let debts = [
            Debt(id: "debt_cena_marcos", name: "Cena con Marcos", person: "Marcos", amount: 18.50, direction: .theyOweMe, created: date(4), paid: false),
            Debt(id: "debt_uber_ana", name: "Uber con Ana", person: "Ana", amount: 12, direction: .iOweThem, created: date(5), due: date(15), paid: true, note: "Pagado por Bizum")
        ]

        return SampleFinanceData(month: month, accounts: accounts, categories: categories, transactions: transactions, budgets: budgets, debts: debts)
    }
}
