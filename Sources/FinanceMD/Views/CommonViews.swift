import FinanceMDCore
import SwiftUI

struct SummaryCard: View {
    var title: String
    var value: String
    var systemImage: String
    var tint: Color
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: systemImage)
                    .foregroundStyle(tint)
                    .frame(width: 22)
                Text(title)
                    .font(.headline)
                Spacer()
            }
            Text(value)
                .font(.system(.title2, design: .rounded, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            if let subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }
}

struct EmptyStateView: View {
    var title: String
    var message: String
    var systemImage: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text(title)
                .font(.headline)
            Text(message)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

struct ErrorBanner: View {
    var message: String
    var dismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(.orange)
            Text(message)
                .font(.callout)
                .lineLimit(2)
            Spacer()
            Button(action: dismiss) {
                Image(systemName: "xmark")
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(.yellow.opacity(0.14), in: RoundedRectangle(cornerRadius: 8))
    }
}

struct MonthSelector: View {
    @EnvironmentObject private var store: FinanceStore

    var body: some View {
        Picker("Mes", selection: $store.selectedMonth) {
            ForEach(store.availableMonths, id: \.self) { month in
                Text(FinanceCalendar.monthDisplayName(month)).tag(month)
            }
        }
        .pickerStyle(.menu)
        .frame(minWidth: 180)
    }
}

struct AmountText: View {
    var amount: Decimal
    var currency: String = "EUR"
    var positiveColor: Color = .green
    var negativeColor: Color = .red

    var body: some View {
        Text(amount.currencyString(currencyCode: currency))
            .monospacedDigit()
            .foregroundStyle(amount < 0 ? negativeColor : positiveColor)
    }
}

struct FinanceToolbarSpacer: View {
    var body: some View {
        Spacer(minLength: 8)
    }
}

extension View {
    func financeErrorAlert(_ message: Binding<String?>) -> some View {
        alert("No se pudo completar la accion", isPresented: Binding(get: {
            message.wrappedValue != nil
        }, set: { isPresented in
            if !isPresented { message.wrappedValue = nil }
        })) {
            Button("OK", role: .cancel) {
                message.wrappedValue = nil
            }
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }
}
