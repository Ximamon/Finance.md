import FinanceMDCore
import SwiftUI

struct TransactionEditorView: View {
    @Environment(\.dismiss) private var dismiss

    var transaction: FinanceTransaction?
    var defaultMonth: String
    var accounts: [Account]
    var categories: [FinanceCategory]
    var onSave: (FinanceTransaction, String?) -> Void

    @State private var date: Date
    @State private var name: String
    @State private var amountText: String
    @State private var type: TransactionType
    @State private var account: String
    @State private var category: String
    @State private var paymentMethod: PaymentMethod
    @State private var paid: Bool
    @State private var note: String
    @State private var validationMessage: String?

    private let originalMonth: String?

    init(
        transaction: FinanceTransaction?,
        defaultMonth: String,
        accounts: [Account],
        categories: [FinanceCategory],
        onSave: @escaping (FinanceTransaction, String?) -> Void
    ) {
        self.transaction = transaction
        self.defaultMonth = defaultMonth
        self.accounts = accounts
        self.categories = categories
        self.onSave = onSave
        self.originalMonth = transaction.map { FinanceCalendar.monthKey(for: $0.date) }

        _date = State(initialValue: transaction?.date ?? FinanceCalendar.dateInMonth(defaultMonth, day: 1))
        _name = State(initialValue: transaction?.name ?? "")
        _amountText = State(initialValue: (transaction?.amount.absoluteValue ?? .zero).markdownAmountString)
        _type = State(initialValue: transaction?.type ?? .expense)
        _account = State(initialValue: transaction?.account ?? accounts.first?.id ?? "banco")
        _category = State(initialValue: transaction?.category ?? categories.first?.id ?? "comida")
        _paymentMethod = State(initialValue: transaction?.paymentMethod ?? .card)
        _paid = State(initialValue: transaction?.paid ?? true)
        _note = State(initialValue: transaction?.note ?? "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(transaction == nil ? "Nueva transaccion" : "Editar transaccion")
                .font(.title2.bold())

            Form {
                DatePicker("Fecha", selection: $date, displayedComponents: .date)
                TextField("Nombre", text: $name)
                TextField("Importe", text: $amountText)
                Picker("Tipo", selection: $type) {
                    ForEach(TransactionType.allCases) { type in
                        Text(type.displayName).tag(type)
                    }
                }
                Picker("Cuenta", selection: $account) {
                    ForEach(accounts) { account in
                        Text(account.name).tag(account.id)
                    }
                    if accounts.isEmpty {
                        Text("banco").tag("banco")
                    }
                }
                Picker("Categoria", selection: $category) {
                    ForEach(categories) { category in
                        Text(category.name).tag(category.id)
                    }
                    if categories.isEmpty {
                        Text("comida").tag("comida")
                    }
                }
                Picker("Metodo", selection: $paymentMethod) {
                    ForEach(PaymentMethod.allCases) { method in
                        Text(method.displayName).tag(method)
                    }
                }
                Toggle("Pagada", isOn: $paid)
                TextField("Nota", text: $note, axis: .vertical)
                    .lineLimit(2...4)
            }
            .formStyle(.grouped)

            if let validationMessage {
                ErrorBanner(message: validationMessage) {
                    self.validationMessage = nil
                }
            }

            HStack {
                Spacer()
                Button("Cancelar") {
                    dismiss()
                }
                Button("Guardar") {
                    save()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 460)
    }

    private func save() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else {
            validationMessage = "El nombre es obligatorio."
            return
        }
        guard let amount = Decimal.parseFinanceAmount(amountText), amount != .zero else {
            validationMessage = "El importe no es valido."
            return
        }

        let transaction = FinanceTransaction(
            id: self.transaction?.id ?? FinanceID.transactionID(date: date, name: cleanName),
            date: date,
            name: cleanName,
            amount: amount.absoluteValue,
            type: type,
            account: account,
            category: category,
            paymentMethod: paymentMethod,
            paid: paid,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        )
        onSave(transaction, originalMonth)
    }
}

extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
