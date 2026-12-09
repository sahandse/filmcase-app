# Filmcase agent instructions

Before UI changes read DESIGN.md and PRODUCT.md. Follow the design review workflow in docs/design-sources.md. Inspect real code and API contracts. Use native Flutter components and theme roles; keep mobile and TV navigation separate. Respect all existing parental, privacy and content-access safeguards. Avoid copying third-party assets or executing third-party scripts without review.
For each change: identify affected screens, implement a small coherent change, add tests where practical, run flutter analyze and flutter test, and report actual verification and remaining limitations. Do not report a visual/device audit without real screenshots or measurements. No production release without approval.
