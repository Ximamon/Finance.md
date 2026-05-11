import FinanceMDCore
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: FinanceStore
    @SceneStorage("selectedSection") private var selectedSectionRawValue: String = AppSection.dashboard.rawValue

    private var selectedSection: Binding<AppSection?> {
        Binding {
            AppSection(rawValue: selectedSectionRawValue) ?? .dashboard
        } set: { newValue in
            selectedSectionRawValue = (newValue ?? .dashboard).rawValue
        }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: selectedSection) {
                ForEach(AppSection.allCases) { section in
                    Label(section.title, systemImage: section.systemImage)
                        .tag(section as AppSection?)
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 180, ideal: 210, max: 250)
        } detail: {
            detailView
                .navigationTitle((selectedSection.wrappedValue ?? .dashboard).title)
        }
    }

    @ViewBuilder
    private var detailView: some View {
        switch selectedSection.wrappedValue ?? .dashboard {
        case .dashboard:
            DashboardView()
        case .transactions:
            TransactionsView()
        case .budgets:
            BudgetsView()
        case .debts:
            DebtsView()
        case .settings:
            SettingsView()
        }
    }
}

