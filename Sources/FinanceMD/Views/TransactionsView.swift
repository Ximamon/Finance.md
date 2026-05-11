import FinanceMDCore
import SwiftUI

private enum TransactionFilter: String, CaseIterable, Identifiable {
    case all
    case income
    case expense

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all:
            return "Todo"
        case .income:
            return "Ingresos"
        case .expense:
            return "Gastos"
        }
    }
}

private struct TransactionEditorContext: Identifiable {
    var id = UUID()
    var transaction: FinanceTransaction?
}

struct TransactionsView: View {
    @EnvironmentObject private var store: FinanceStore
    @State private var typeFilter: TransactionFilter = .all
    @State private var accountFilter = "all"
    @State private var editorContext: TransactionEditorContext?
    @State private var errorMessage: String?

    private var filteredTransactions: [FinanceTransaction] {
        FinanceCalculator.transactions(in: store.selectedMonth, from: store.transactions)
            .filter { transaction in
                switch typeFilter {
                case .all:
                    return true
                case .income:
                    return transaction.type == .income
                case .expense:
                    return transaction.type == .expense
                }
            }
            .filter { accountFilter == "all" || $0.account == accountFilter }
    }

    private var groupedTransactions: [(String, [FinanceTransaction])] {
        Dictionary(grouping: filteredTransactions) { FinanceCalendar.dateString($0.date) }
            .map { ($0.key, $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.0 > $1.0 }
    }

    var body: some View {
        VStack(spacing: 0) {
            filterBar
            Divider()

            if filteredTransactions.isEmpty {
                EmptyStateView(title: "Sin transacciones", message: "Crea una transaccion o ajusta los filtros.", systemImage: "list.bullet.rectangle")
            } else {
                List {
                    ForEach(groupedTransactions, id: \.0) { day, transactions in
                        Section(day) {
                            ForEach(transactions) { transaction in
                                TransactionRow(transaction: transaction)
                                    .contextMenu {
                                        Button("Editar") {
                                            editorContext = TransactionEditorContext(transaction: transaction)
                                        }
                                        Button("Borrar", role: .destructive) {
                                            delete(transaction)
                                        }
                                    }
                            }
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    editorContext = TransactionEditorContext(transaction: nil)
                } label: {
                    Label("Nueva transaccion", systemImage: "plus")
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .newTransactionRequested)) { _ in
            editorContext = TransactionEditorContext(transaction: nil)
        }
        .sheet(item: $editorContext) { context in
            TransactionEditorView(
                transaction: context.transaction,
                defaultMonth: store.selectedMonth,
                accounts: store.accounts,
                categories: store.categories
            ) { transaction, originalMonth in
                do {
                    if context.transaction == nil {
                        try store.addTransaction(transaction)
                    } else {
                        try store.updateTransaction(transaction, originalMonth: originalMonth)
                    }
                    editorContext = nil
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        }
        .financeErrorAlert($errorMessage)
    }

    private var filterBar: some View {
        HStack(spacing: 12) {
            MonthSelector()

            Picker("Tipo", selection: $typeFilter) {
                ForEach(TransactionFilter.allCases) { filter in
                    Text(filter.title).tag(filter)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 260)

            Picker("Cuenta", selection: $accountFilter) {
                Text("Todas").tag("all")
                ForEach(store.accounts) { account in
                    Text(account.name).tag(account.id)
                }
            }
            .pickerStyle(.menu)
            .frame(minWidth: 160)

            Spacer()

            Text("\(filteredTransactions.count) movimientos")
                .foregroundStyle(.secondary)
        }
        .padding(16)
    }

    private func delete(_ transaction: FinanceTransaction) {
        do {
            try store.deleteTransaction(id: transaction.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct TransactionRow: View {
    @EnvironmentObject private var store: FinanceStore
    var transaction: FinanceTransaction

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: transaction.type == .income ? "arrow.down.left.circle.fill" : "arrow.up.right.circle.fill")
                .foregroundStyle(transaction.type == .income ? .green : .red)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 3) {
                Text(transaction.name)
                    .font(.headline)
                HStack(spacing: 8) {
                    Text(transaction.category)
                    Text(transaction.account)
                    Text(transaction.paymentMethod.displayName)
                    if !transaction.paid {
                        Label("Pendiente", systemImage: "clock")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            AmountText(amount: FinanceCalculator.signedAmount(for: transaction), currency: store.currency)
                .font(.headline)
        }
        .padding(.vertical, 4)
    }
}
