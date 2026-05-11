import FinanceMDCore
import SwiftUI

private struct BudgetEditorContext: Identifiable {
    var id = UUID()
    var budget: Budget?
}

struct BudgetsView: View {
    @EnvironmentObject private var store: FinanceStore
    @State private var editorContext: BudgetEditorContext?
    @State private var errorMessage: String?

    private var monthBudgets: [Budget] {
        store.budgets
            .filter { $0.month == store.selectedMonth }
            .sorted { $0.category < $1.category }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()

            if monthBudgets.isEmpty {
                EmptyStateView(title: "Sin presupuestos", message: "Crea limites mensuales por categoria para seguir el gasto.", systemImage: "chart.pie")
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(monthBudgets) { budget in
                            BudgetProgressRow(progress: FinanceCalculator.budgetProgress(for: budget, transactions: store.transactions))
                                .contextMenu {
                                    Button("Editar") {
                                        editorContext = BudgetEditorContext(budget: budget)
                                    }
                                    Button("Borrar", role: .destructive) {
                                        delete(budget)
                                    }
                                }
                        }
                    }
                    .padding(20)
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    editorContext = BudgetEditorContext(budget: nil)
                } label: {
                    Label("Nuevo presupuesto", systemImage: "plus")
                }
            }
        }
        .sheet(item: $editorContext) { context in
            BudgetEditorView(
                budget: context.budget,
                month: store.selectedMonth,
                categories: store.categories,
                currency: store.currency
            ) { budget in
                do {
                    try store.upsertBudget(budget)
                    editorContext = nil
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        }
        .financeErrorAlert($errorMessage)
    }

    private var header: some View {
        HStack {
            MonthSelector()
            Spacer()
            let totalLimit = monthBudgets.reduce(Decimal.zero) { $0 + $1.limit }
            let spent = FinanceCalculator.expenses(in: store.selectedMonth, transactions: store.transactions)
            VStack(alignment: .trailing, spacing: 2) {
                Text("Gastado \(spent.currencyString(currencyCode: store.currency))")
                    .font(.headline)
                Text("Limite \(totalLimit.currencyString(currencyCode: store.currency))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
    }

    private func delete(_ budget: Budget) {
        do {
            try store.deleteBudget(id: budget.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct BudgetProgressRow: View {
    var progress: BudgetProgress

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(progress.budget.category)
                        .font(.headline)
                    Text(progress.budget.month)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(progress.spent.currencyString(currencyCode: progress.budget.currency)) / \(progress.budget.limit.currencyString(currencyCode: progress.budget.currency))")
                        .font(.headline)
                    Text(progress.isExceeded ? "Superado" : "Disponible \(progress.remaining.currencyString(currencyCode: progress.budget.currency))")
                        .font(.caption)
                        .foregroundStyle(progress.isExceeded ? .red : .secondary)
                }
            }

            ProgressView(value: min(max(progress.fraction, 0), 1))
                .tint(progress.isExceeded ? .red : .green)
        }
        .padding(16)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }
}
