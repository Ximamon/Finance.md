import FinanceMDCore
import SwiftUI

struct BudgetEditorView: View {
    @Environment(\.dismiss) private var dismiss

    var budget: Budget?
    var month: String
    var categories: [FinanceCategory]
    var currency: String
    var onSave: (Budget) -> Void

    @State private var category: String
    @State private var limitText: String
    @State private var validationMessage: String?

    init(budget: Budget?, month: String, categories: [FinanceCategory], currency: String, onSave: @escaping (Budget) -> Void) {
        self.budget = budget
        self.month = month
        self.categories = categories
        self.currency = currency
        self.onSave = onSave
        _category = State(initialValue: budget?.category ?? categories.first?.id ?? "comida")
        _limitText = State(initialValue: (budget?.limit ?? .zero).markdownAmountString)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(budget == nil ? "Nuevo presupuesto" : "Editar presupuesto")
                .font(.title2.bold())

            Form {
                Text(FinanceCalendar.monthDisplayName(month))
                    .foregroundStyle(.secondary)
                Picker("Categoria", selection: $category) {
                    ForEach(categories) { category in
                        Text(category.name).tag(category.id)
                    }
                    if categories.isEmpty {
                        Text("comida").tag("comida")
                    }
                }
                TextField("Limite", text: $limitText)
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
        guard let limit = Decimal.parseFinanceAmount(limitText), limit > .zero else {
            validationMessage = "El limite debe ser un importe positivo."
            return
        }

        onSave(
            Budget(
                id: budget?.id ?? FinanceID.budgetID(month: month, category: category),
                month: month,
                category: category,
                limit: limit.absoluteValue,
                currency: currency
            )
        )
    }
}
