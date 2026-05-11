import FinanceMDCore
import SwiftUI

private struct AccountEditorContext: Identifiable {
    var id = UUID()
    var account: Account?
}

private struct CategoryEditorContext: Identifiable {
    var id = UUID()
    var category: FinanceCategory?
}

struct SettingsView: View {
    @EnvironmentObject private var store: FinanceStore
    @State private var errorMessage: String?
    @State private var accountEditor: AccountEditorContext?
    @State private var categoryEditor: CategoryEditorContext?
    @State private var exportedSummaryPath: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                folderSection
                issuesSection
                accountsSection
                categoriesSection
            }
            .padding(24)
        }
        .sheet(item: $accountEditor) { context in
            AccountEditorView(account: context.account, currency: store.currency) { account in
                do {
                    try store.upsertAccount(account)
                    accountEditor = nil
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        }
        .sheet(item: $categoryEditor) { context in
            CategoryEditorView(category: context.category) { category in
                do {
                    try store.upsertCategory(category)
                    categoryEditor = nil
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        }
        .financeErrorAlert($errorMessage)
    }

    private var folderSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Carpeta local")
                .font(.title3.bold())

            HStack(spacing: 12) {
                Image(systemName: "folder")
                    .foregroundStyle(.blue)
                Text(store.rootURL?.path ?? "Sin carpeta seleccionada")
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .foregroundStyle(store.rootURL == nil ? .secondary : .primary)
                Spacer()
            }
            .padding(12)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))

            HStack {
                Button {
                    chooseFolder()
                } label: {
                    Label("Elegir carpeta", systemImage: "folder")
                }

                Button {
                    run {
                        try store.createInitialStructure(includeExamples: true)
                    }
                } label: {
                    Label("Crear estructura inicial", systemImage: "square.and.arrow.down")
                }
                .disabled(!store.hasFolder)

                Button {
                    run {
                        try store.reload()
                    }
                } label: {
                    Label("Recargar", systemImage: "arrow.clockwise")
                }
                .disabled(!store.hasFolder)

                Button {
                    run {
                        let url = try store.exportMonthlySummary(month: store.selectedMonth)
                        exportedSummaryPath = url.path
                    }
                } label: {
                    Label("Exportar resumen mensual", systemImage: "doc.badge.plus")
                }
                .disabled(!store.hasFolder)
            }

            if let exportedSummaryPath {
                Text("Resumen exportado: \(exportedSummaryPath)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
    }

    private var issuesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Lectura Markdown")
                .font(.title3.bold())

            if store.parseIssues.isEmpty {
                Label("Sin errores de parseo", systemImage: "checkmark.circle")
                    .foregroundStyle(.green)
            } else {
                ForEach(store.parseIssues) { issue in
                    ErrorBanner(message: issue.readableMessage) {}
                }
            }
        }
    }

    private var accountsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Cuentas")
                    .font(.title3.bold())
                Spacer()
                Button {
                    accountEditor = AccountEditorContext(account: nil)
                } label: {
                    Label("Nueva cuenta", systemImage: "plus")
                }
                .disabled(!store.hasFolder)
            }

            if store.accounts.isEmpty {
                Text("No hay cuentas.")
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(store.accounts) { account in
                        HStack {
                            Image(systemName: account.type.systemImage)
                                .foregroundStyle(.secondary)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(account.name)
                                    .font(.headline)
                                Text("\(account.id) · \(account.type.displayName)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(account.initialBalance.currencyString(currencyCode: account.currency))
                                .monospacedDigit()
                            Button {
                                accountEditor = AccountEditorContext(account: account)
                            } label: {
                                Image(systemName: "pencil")
                            }
                            Button(role: .destructive) {
                                run {
                                    try store.deleteAccount(id: account.id)
                                }
                            } label: {
                                Image(systemName: "trash")
                            }
                        }
                        .padding(.vertical, 8)
                        Divider()
                    }
                }
            }
        }
    }

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Categorias")
                    .font(.title3.bold())
                Spacer()
                Button {
                    categoryEditor = CategoryEditorContext(category: nil)
                } label: {
                    Label("Nueva categoria", systemImage: "plus")
                }
                .disabled(!store.hasFolder)
            }

            if store.categories.isEmpty {
                Text("No hay categorias.")
                    .foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 12)], spacing: 12) {
                    ForEach(store.categories) { category in
                        HStack(spacing: 10) {
                            Image(systemName: category.icon?.nilIfEmpty ?? "tag")
                                .foregroundStyle(category.colorValue)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(category.name)
                                    .font(.headline)
                                Text(category.id)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button {
                                categoryEditor = CategoryEditorContext(category: category)
                            } label: {
                                Image(systemName: "pencil")
                            }
                            .buttonStyle(.plain)
                            Button(role: .destructive) {
                                run {
                                    try store.deleteCategory(id: category.id)
                                }
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(12)
                        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
    }

    private func chooseFolder() {
        guard let url = FolderPicker.chooseFolder() else { return }
        run {
            try store.loadFolder(url)
        }
    }

    private func run(_ action: () throws -> Void) {
        do {
            try action()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private extension AccountType {
    var systemImage: String {
        switch self {
        case .cash:
            return "banknote"
        case .card:
            return "creditcard"
        case .bank:
            return "building.columns"
        case .savings:
            return "safe"
        case .debt:
            return "person.crop.circle.badge.exclamationmark"
        case .other:
            return "circle.grid.2x2"
        }
    }
}

private extension FinanceCategory {
    var colorValue: Color {
        switch color?.lowercased() {
        case "green":
            return .green
        case "pink":
            return .pink
        case "orange":
            return .orange
        case "blue":
            return .blue
        case "purple":
            return .purple
        case "mint":
            return .mint
        case "red":
            return .red
        case "yellow":
            return .yellow
        default:
            return .secondary
        }
    }
}
