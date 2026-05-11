# Finance.md
Local-first personal finance manager for macOS, powered by Markdown and compatible with Obsidian.

## Primera version funcional

Finance.md es una app macOS nativa construida con SwiftUI y Swift Package Manager. Guarda cuentas, categorias, transacciones, presupuestos y deudas en archivos Markdown estructurados dentro de una carpeta local elegida por el usuario.

## Abrir en Xcode

Abre `Package.swift` con Xcode y ejecuta el producto `FinanceMD`.

## Ejecutar desde terminal

```bash
./script/build_and_run.sh
```

El script compila el paquete, genera `dist/FinanceMD.app` y lo abre como app macOS.

## Tests

```bash
swift test
```

## Estructura Markdown

La app crea y lee esta estructura en la carpeta de finanzas:

```text
config/accounts.md
config/categories.md
budgets/YYYY-MM.md
debts/debts.md
summaries/YYYY-MM.md
YYYY/01-enero.md
```
