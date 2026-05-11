import FinanceMDCore
import SwiftUI

private enum DebtFilter: String, CaseIterable, Identifiable {
    case pending
    case paid
    case all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pending:
            return "Pendientes"
        case .paid:
            return "Pagadas"
        case .all:
            return "Todas"
        }
    }
}

private struct DebtEditorContext: Identifiable {
    var id = UUID()
    var debt: Debt?
}

struct DebtsView: View {
    @EnvironmentObject private var store: FinanceStore
    @State private var filter: DebtFilter = .pending
    @State private var editorContext: DebtEditorContext?
    @State private var errorMessage: String?

    private var filteredDebts: [Debt] {
        store.debts
            .filter { debt in
                switch filter {
                case .pending:
                    return !debt.paid
                case .paid:
                    return debt.paid
                case .all:
                    return true
                }
            }
            .sorted {
                if $0.paid == $1.paid { return $0.created > $1.created }
                return !$0.paid && $1.paid
            }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Picker("Estado", selection: $filter) {
                    ForEach(DebtFilter.allCases) { filter in
                        Text(filter.title).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 260)
                Spacer()
            }
            .padding(16)
            Divider()

            if filteredDebts.isEmpty {
                EmptyStateView(title: "Sin deudas", message: "Crea deudas pendientes o cambia el filtro.", systemImage: "person.2")
            } else {
                List(filteredDebts) { debt in
                    DebtRow(debt: debt) {
                        toggle(debt)
                    }
                    .contextMenu {
                        Button("Editar") {
                            editorContext = DebtEditorContext(debt: debt)
                        }
                        Button(debt.paid ? "Marcar pendiente" : "Marcar pagada") {
                            toggle(debt)
                        }
                        Button("Borrar", role: .destructive) {
                            delete(debt)
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    editorContext = DebtEditorContext(debt: nil)
                } label: {
                    Label("Nueva deuda", systemImage: "plus")
                }
            }
        }
        .sheet(item: $editorContext) { context in
            DebtEditorView(debt: context.debt, currency: store.currency) { debt in
                do {
                    try store.upsertDebt(debt)
                    editorContext = nil
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        }
        .financeErrorAlert($errorMessage)
    }

    private func toggle(_ debt: Debt) {
        do {
            try store.toggleDebtPaid(debt)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func delete(_ debt: Debt) {
        do {
            try store.deleteDebt(id: debt.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct DebtRow: View {
    @EnvironmentObject private var store: FinanceStore
    var debt: Debt
    var togglePaid: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: togglePaid) {
                Image(systemName: debt.paid ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(debt.paid ? .green : .secondary)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(debt.name)
                        .font(.headline)
                    Text(debt.direction.displayName)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.quaternary, in: Capsule())
                }
                HStack(spacing: 8) {
                    if let person = debt.person {
                        Text(person)
                    }
                    Text("Creada \(FinanceCalendar.dateString(debt.created))")
                    if let due = debt.due {
                        Text("Vence \(FinanceCalendar.dateString(due))")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            AmountText(
                amount: debt.direction == .theyOweMe ? debt.amount.absoluteValue : -debt.amount.absoluteValue,
                currency: store.currency
            )
            .font(.headline)
        }
        .padding(.vertical, 5)
    }
}
