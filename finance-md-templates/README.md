# LedgerMD — Plantillas Markdown financieras

Estas plantillas definen un formato de finanzas personales basado en Markdown estructurado.

La idea es que la app escriba y lea estos archivos, pero que también sean razonablemente cómodos de consultar desde Obsidian.

## Estructura sugerida

```text
Finanzas/
├── config/
│   ├── accounts.md
│   └── categories.md
├── budgets/
│   └── 2026-01.md
├── debts/
│   └── debts.md
├── summaries/
│   └── 2026-01.md
└── 2026/
    └── 01-enero.md
```

## Bloques soportados

- `transaction`
- `budget`
- `debt`
- `account`
- `category`

Cada bloque usa pares `clave: valor` para facilitar el parseo.
