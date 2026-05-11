import FinanceMDCore
import SwiftUI

struct DebtEditorView: View {
    @Environment(\.dismiss) private var dismiss

    var debt: Debt?
    var currency: String
    var onSave: (Debt) -> Void

    @State private var name: String
    @State private var person: String
    @State private var amountText: String
    @State private var direction: DebtDirection
    @State private var created: Date
    @State private var hasDueDate: Bool
    @State private var due: Date
    @State private var paid: Bool
    @State private var note: String
    @State private var validationMessage: String?

    init(debt: Debt?, currency: String, onSave: @escaping (Debt) -> Void) {
        self.debt = debt
        self.currency = currency
        self.onSave = onSave
        _name = State(initialValue: debt?.name ?? "")
        _person = State(initialValue: debt?.person ?? "")
        _amountText = State(initialValue: (debt?.amount.absoluteValue ?? .zero).markdownAmountString)
        _direction = State(initialValue: debt?.direction ?? .theyOweMe)
        _created = State(initialValue: debt?.created ?? Date())
        _hasDueDate = State(initialValue: debt?.due != nil)
        _due = State(initialValue: debt?.due ?? Date())
        _paid = State(initialValue: debt?.paid ?? false)
        _note = State(initialValue: debt?.note ?? "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(debt == nil ? "Nueva deuda" : "Editar deuda")
                .font(.title2.bold())

            Form {
                TextField("Nombre", text: $name)
                TextField("Persona", text: $person)
                TextField("Importe", text: $amountText)
                Picker("Direccion", selection: $direction) {
                    ForEach(DebtDirection.allCases) { direction in
                        Text(direction.displayName).tag(direction)
                    }
                }
                DatePicker("Creada", selection: $created, displayedComponents: .date)
                Toggle("Tiene vencimiento", isOn: $hasDueDate)
                if hasDueDate {
                    DatePicker("Vence", selection: $due, displayedComponents: .date)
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
        guard let amount = Decimal.parseFinanceAmount(amountText), amount > .zero else {
            validationMessage = "El importe debe ser positivo."
            return
        }

        onSave(
            Debt(
                id: debt?.id ?? FinanceID.debtID(name: cleanName),
                name: cleanName,
                person: person.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty,
                amount: amount.absoluteValue,
                direction: direction,
                created: created,
                due: hasDueDate ? due : nil,
                paid: paid,
                note: note.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
            )
        )
    }
}

