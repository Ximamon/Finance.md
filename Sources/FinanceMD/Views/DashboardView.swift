import FinanceMDCore
import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var store: FinanceStore
    @State private var errorMessage: String?

    private var monthTransactions: [FinanceTransaction] {
        FinanceCalculator.transactions(in: store.selectedMonth, from: store.transactions)
    }

    private var monthlySummary: MonthlySummary {
        FinanceCalculator.monthlySummary(month: store.selectedMonth, transactions: store.transactions)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if !store.hasFolder {
                    noFolderPanel
                }

                header
                summaryGrid
                annualStrip
                recentTransactions
            }
            .padding(24)
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                MonthSelector()
            }
        }
        .financeErrorAlert($errorMessage)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(FinanceCalendar.monthDisplayName(store.selectedMonth))
                .font(.largeTitle.bold())
            Text(store.rootURL?.path ?? "Elige una carpeta local para empezar")
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var summaryGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 210), spacing: 14)], spacing: 14) {
            SummaryCard(
                title: "Saldo estimado",
                value: FinanceCalculator.estimatedTotalBalance(accounts: store.accounts, transactions: store.transactions).currencyString(currencyCode: store.currency),
                systemImage: "banknote",
                tint: .blue,
                subtitle: "Cuentas iniciales + movimientos"
            )
            SummaryCard(
                title: "Ingresos",
                value: monthlySummary.income.currencyString(currencyCode: store.currency),
                systemImage: "arrow.down.circle",
                tint: .green,
                subtitle: "Este mes"
            )
            SummaryCard(
                title: "Gastos",
                value: monthlySummary.expenses.currencyString(currencyCode: store.currency),
                systemImage: "arrow.up.circle",
                tint: .red,
                subtitle: "Este mes"
            )
            SummaryCard(
                title: "Balance",
                value: monthlySummary.balance.currencyString(currencyCode: store.currency),
                systemImage: "equal.circle",
                tint: monthlySummary.balance >= 0 ? .green : .red,
                subtitle: "Ingresos - gastos"
            )
        }
    }

    private var annualStrip: some View {
        let year = Int(store.selectedMonth.prefix(4)) ?? FinanceCalendar.calendar.component(.year, from: Date())
        let annual = FinanceCalculator.annualSummary(year: year, transactions: store.transactions)
        return HStack(spacing: 16) {
            Label("Resumen \(year)", systemImage: "calendar")
                .font(.headline)
            Spacer()
            Text("Ingresos \(annual.income.currencyString(currencyCode: store.currency))")
            Text("Gastos \(annual.expenses.currencyString(currencyCode: store.currency))")
            AmountText(amount: annual.balance, currency: store.currency)
        }
        .font(.callout)
        .padding(14)
        .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 8))
    }

    private var recentTransactions: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ultimas transacciones")
                .font(.title3.bold())

            if monthTransactions.isEmpty {
                EmptyStateView(title: "Sin transacciones", message: "Añade movimientos o crea datos de ejemplo desde Configuracion.", systemImage: "tray")
                    .frame(height: 260)
            } else {
                VStack(spacing: 0) {
                    ForEach(monthTransactions.prefix(8)) { transaction in
                        HStack(spacing: 12) {
                            Image(systemName: transaction.type == .income ? "arrow.down.left.circle" : "arrow.up.right.circle")
                                .foregroundStyle(transaction.type == .income ? .green : .red)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(transaction.name)
                                    .font(.headline)
                                Text("\(FinanceCalendar.dateString(transaction.date)) · \(transaction.category) · \(transaction.account)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            AmountText(amount: FinanceCalculator.signedAmount(for: transaction), currency: store.currency)
                        }
                        .padding(.vertical, 10)
                        Divider()
                    }
                }
            }
        }
    }

    private var noFolderPanel: some View {
        HStack(spacing: 14) {
            Image(systemName: "folder.badge.plus")
                .font(.title2)
                .foregroundStyle(.blue)
            VStack(alignment: .leading, spacing: 4) {
                Text("No hay carpeta de finanzas seleccionada")
                    .font(.headline)
                Text("La app creara la estructura Markdown inicial si la carpeta esta vacia.")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                chooseFolder()
            } label: {
                Label("Elegir carpeta", systemImage: "folder")
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private func chooseFolder() {
        guard let url = FolderPicker.chooseFolder() else { return }
        do {
            try store.loadFolder(url)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
