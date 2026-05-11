import Foundation

public struct Transaction: Identifiable, Hashable, Codable {
    public var id: String
    public var date: Date
    public var name: String
    public var amount: Decimal
    public var type: TransactionType
    public var account: String
    public var category: String
    public var paymentMethod: PaymentMethod
    public var paid: Bool
    public var note: String?

    public init(
        id: String,
        date: Date,
        name: String,
        amount: Decimal,
        type: TransactionType,
        account: String,
        category: String,
        paymentMethod: PaymentMethod,
        paid: Bool,
        note: String? = nil
    ) {
        self.id = id
        self.date = date
        self.name = name
        self.amount = amount
        self.type = type
        self.account = account
        self.category = category
        self.paymentMethod = paymentMethod
        self.paid = paid
        self.note = note
    }
}

public enum TransactionType: String, Codable, CaseIterable, Identifiable {
    case income
    case expense

    public var id: String { rawValue }
}

public enum PaymentMethod: String, Codable, CaseIterable, Identifiable {
    case cash
    case card
    case bankTransfer
    case bizum
    case other

    public var id: String { rawValue }
}

public struct Account: Identifiable, Hashable, Codable {
    public var id: String
    public var name: String
    public var type: AccountType
    public var initialBalance: Decimal
    public var currency: String

    public init(
        id: String,
        name: String,
        type: AccountType,
        initialBalance: Decimal,
        currency: String
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.initialBalance = initialBalance
        self.currency = currency
    }
}

public enum AccountType: String, Codable, CaseIterable, Identifiable {
    case cash
    case card
    case bank
    case savings
    case debt
    case other

    public var id: String { rawValue }
}

public struct Category: Identifiable, Hashable, Codable {
    public var id: String
    public var name: String
    public var icon: String?
    public var color: String?

    public init(id: String, name: String, icon: String? = nil, color: String? = nil) {
        self.id = id
        self.name = name
        self.icon = icon
        self.color = color
    }
}

public struct Budget: Identifiable, Hashable, Codable {
    public var id: String
    public var month: String
    public var category: String
    public var limit: Decimal
    public var currency: String

    public init(id: String, month: String, category: String, limit: Decimal, currency: String) {
        self.id = id
        self.month = month
        self.category = category
        self.limit = limit
        self.currency = currency
    }
}

public struct Debt: Identifiable, Hashable, Codable {
    public var id: String
    public var name: String
    public var person: String?
    public var amount: Decimal
    public var direction: DebtDirection
    public var created: Date
    public var due: Date?
    public var paid: Bool
    public var note: String?

    public init(
        id: String,
        name: String,
        person: String? = nil,
        amount: Decimal,
        direction: DebtDirection,
        created: Date,
        due: Date? = nil,
        paid: Bool,
        note: String? = nil
    ) {
        self.id = id
        self.name = name
        self.person = person
        self.amount = amount
        self.direction = direction
        self.created = created
        self.due = due
        self.paid = paid
        self.note = note
    }
}

public enum DebtDirection: String, Codable, CaseIterable, Identifiable {
    case iOweThem
    case theyOweMe

    public var id: String { rawValue }
}

