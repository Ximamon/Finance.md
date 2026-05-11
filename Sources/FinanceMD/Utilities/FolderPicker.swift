import AppKit
import Foundation

enum FolderPicker {
    @MainActor
    static func chooseFolder() -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.prompt = "Elegir"
        panel.message = "Elige o crea la carpeta local de finanzas"
        return panel.runModal() == .OK ? panel.url : nil
    }
}

