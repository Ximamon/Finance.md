import FinanceMDCore
import SwiftUI

struct AccountEditorView: View {
    @Environment(\.dismiss) private var dismiss

    var account: Account?
    var currency: String
    var onSave: (Account) -> Void

    @State private var id: String
    @State private var name: String
    @State private var type: AccountType
    @State private var initialBalanceText: String
    @State private var validationMessage: String?

    init(account: Account?, currency: String, onSave: @escaping (Account) -> Void) {
        self.account = account
        self.currency = currency
        self.onSave = onSave
        _id = State(initialValue: account?.id ?? "")
        _name = State(initialValue: account?.name ?? "")
        _type = State(initialValue: account?.type ?? .bank)
        _initialBalanceText = State(initialValue: (account?.initialBalance ?? .zero).markdownAmountString)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(account == nil ? "Nueva cuenta" : "Editar cuenta")
                .font(.title2.bold())

            Form {
                TextField("ID", text: $id)
                    .disabled(account != nil)
                TextField("Nombre", text: $name)
                Picker("Tipo", selection: $type) {
                    ForEach(AccountType.allCases) { type in
                        Text(type.displayName).tag(type)
                    }
                }
                TextField("Saldo inicial", text: $initialBalanceText)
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
        .frame(width: 420)
    }

    private func save() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanID = id.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty ?? FinanceID.slug(cleanName)
        guard !cleanName.isEmpty, !cleanID.isEmpty else {
            validationMessage = "El nombre y el ID son obligatorios."
            return
        }
        guard let balance = Decimal.parseFinanceAmount(initialBalanceText) else {
            validationMessage = "El saldo inicial no es valido."
            return
        }
        onSave(Account(id: cleanID, name: cleanName, type: type, initialBalance: balance, currency: currency))
    }
}

struct CategoryEditorView: View {
    @Environment(\.dismiss) private var dismiss

    var category: FinanceCategory?
    var onSave: (FinanceCategory) -> Void

    @State private var id: String
    @State private var name: String
    @State private var icon: String
    @State private var color: String
    @State private var validationMessage: String?

    init(category: FinanceCategory?, onSave: @escaping (FinanceCategory) -> Void) {
        self.category = category
        self.onSave = onSave
        _id = State(initialValue: category?.id ?? "")
        _name = State(initialValue: category?.name ?? "")
        _icon = State(initialValue: category?.icon ?? "tag")
        _color = State(initialValue: category?.color ?? "blue")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(category == nil ? "Nueva categoria" : "Editar categoria")
                .font(.title2.bold())

            Form {
                TextField("ID", text: $id)
                    .disabled(category != nil)
                TextField("Nombre", text: $name)
                TextField("Icono SF Symbols", text: $icon)
                Picker("Color", selection: $color) {
                    ForEach(["green", "pink", "orange", "blue", "purple", "mint", "red", "yellow"], id: \.self) { color in
                        Text(color).tag(color)
                    }
                }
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
        .frame(width: 420)
    }

    private func save() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanID = id.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty ?? FinanceID.slug(cleanName)
        guard !cleanName.isEmpty, !cleanID.isEmpty else {
            validationMessage = "El nombre y el ID son obligatorios."
            return
        }
        onSave(
            FinanceCategory(
                id: cleanID,
                name: cleanName,
                icon: icon.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty,
                color: color.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
            )
        )
    }
}
