import Foundation

public enum FinanceMarkdownParser {
    public static func parseTransactions(from markdown: String, source: String? = nil) -> ParseResult<Transaction> {
        parseBlocks(language: "transaction", from: markdown, source: source) { block in
            Transaction(
                id: try block.required("id"),
                date: try parseDate(block.required("date"), field: "date"),
                name: try block.required("name"),
                amount: try parseDecimal(block.required("amount"), field: "amount"),
                type: try parseEnum(TransactionType.self, block.required("type"), field: "type"),
                account: try block.required("account"),
                category: try block.required("category"),
                paymentMethod: try parsePaymentMethod(block.required("payment_method")),
                paid: try parseBool(block.required("paid"), field: "paid"),
                note: block.optional("note")
            )
        }
    }

    public static func parseBudgets(from markdown: String, source: String? = nil) -> ParseResult<Budget> {
        let month = FrontMatter.value("month", in: markdown) ?? FinanceCalendar.currentMonth()
        let currency = FrontMatter.value("currency", in: markdown) ?? "EUR"
        return parseBlocks(language: "budget", from: markdown, source: source) { block in
            Budget(
                id: try block.required("id"),
                month: month,
                category: try block.required("category"),
                limit: try parseDecimal(block.required("limit"), field: "limit"),
                currency: block.optional("currency") ?? currency
            )
        }
    }

    public static func parseDebts(from markdown: String, source: String? = nil) -> ParseResult<Debt> {
        parseBlocks(language: "debt", from: markdown, source: source) { block in
            Debt(
                id: try block.required("id"),
                name: try block.required("name"),
                person: block.optional("person"),
                amount: try parseDecimal(block.required("amount"), field: "amount"),
                direction: try parseDebtDirection(block.required("direction")),
                created: try parseDate(block.required("created"), field: "created"),
                due: try block.optional("due").map { try parseDate($0, field: "due") },
                paid: try parseBool(block.required("paid"), field: "paid"),
                note: block.optional("note")
            )
        }
    }

    public static func parseAccounts(from markdown: String, source: String? = nil) -> ParseResult<Account> {
        let currency = FrontMatter.value("currency", in: markdown) ?? "EUR"
        return parseBlocks(language: "account", from: markdown, source: source) { block in
            Account(
                id: try block.required("id"),
                name: try block.required("name"),
                type: try parseEnum(AccountType.self, block.required("type"), field: "type"),
                initialBalance: try parseDecimal(block.required("initial_balance"), field: "initial_balance"),
                currency: block.optional("currency") ?? currency
            )
        }
    }

    public static func parseCategories(from markdown: String, source: String? = nil) -> ParseResult<Category> {
        parseBlocks(language: "category", from: markdown, source: source) { block in
            Category(
                id: try block.required("id"),
                name: try block.required("name"),
                icon: block.optional("icon"),
                color: block.optional("color")
            )
        }
    }

    private static func parseBlocks<Value>(
        language: String,
        from markdown: String,
        source: String?,
        build: (KeyValueBlock) throws -> Value
    ) -> ParseResult<Value> {
        var result = ParseResult<Value>()

        for block in MarkdownBlockExtractor.blocks(in: markdown) where block.language == language {
            let values = KeyValueBlock(body: block.body, startLine: block.startLine, source: source)
            do {
                result.values.append(try build(values))
            } catch {
                result.issues.append(
                    ParseIssue(
                        source: source,
                        line: block.startLine,
                        message: error.localizedDescription
                    )
                )
            }
        }

        return result
    }

    private static func parseDecimal(_ value: String, field: String) throws -> Decimal {
        guard let decimal = Decimal.parseFinanceAmount(value) else {
            throw BlockParseError.invalidField(field, value)
        }
        return decimal
    }

    private static func parseDate(_ value: String, field: String) throws -> Date {
        guard let date = FinanceCalendar.parseDate(value) else {
            throw BlockParseError.invalidField(field, value)
        }
        return date
    }

    private static func parseBool(_ value: String, field: String) throws -> Bool {
        switch value.lowercased() {
        case "true", "yes", "1":
            return true
        case "false", "no", "0":
            return false
        default:
            throw BlockParseError.invalidField(field, value)
        }
    }

    private static func parseEnum<Value: RawRepresentable>(_ type: Value.Type, _ value: String, field: String) throws -> Value where Value.RawValue == String {
        guard let parsed = Value(rawValue: value) else {
            throw BlockParseError.invalidField(field, value)
        }
        return parsed
    }

    private static func parsePaymentMethod(_ value: String) throws -> PaymentMethod {
        switch value {
        case "cash":
            return .cash
        case "card":
            return .card
        case "bank_transfer", "bankTransfer":
            return .bankTransfer
        case "bizum":
            return .bizum
        case "other":
            return .other
        default:
            throw BlockParseError.invalidField("payment_method", value)
        }
    }

    private static func parseDebtDirection(_ value: String) throws -> DebtDirection {
        switch value {
        case "i_owe_them", "iOweThem":
            return .iOweThem
        case "they_owe_me", "theyOweMe":
            return .theyOweMe
        default:
            throw BlockParseError.invalidField("direction", value)
        }
    }
}

