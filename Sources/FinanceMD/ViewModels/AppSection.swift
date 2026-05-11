import Foundation

enum AppSection: String, CaseIterable, Identifiable {
    case dashboard
    case transactions
    case budgets
    case debts
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dashboard:
            return "Dashboard"
        case .transactions:
            return "Transacciones"
        case .budgets:
            return "Presupuestos"
        case .debts:
            return "Deudas"
        case .settings:
            return "Configuracion"
        }
    }

    var systemImage: String {
        switch self {
        case .dashboard:
            return "gauge.with.dots.needle.67percent"
        case .transactions:
            return "list.bullet.rectangle"
        case .budgets:
            return "chart.pie"
        case .debts:
            return "person.crop.circle.badge.exclamationmark"
        case .settings:
            return "gearshape"
        }
    }
}

