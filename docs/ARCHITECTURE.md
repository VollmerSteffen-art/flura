# How Flura is built

Flura is deliberately small. Every file has one job.

```
flura/
├── Package.swift              Swift package, one executable target "Flura"
├── Sources/Flura/
│   ├── FluraApp.swift         entry point, DocumentGroup (New/Open/Save for free)
│   ├── FluraDocument.swift    the document = plain UTF-8 Typst text
│   ├── EditorView.swift       window: text editor | PDF preview, toolbar
│   ├── PreviewModel.swift     debounced live preview (0.4 s after typing stops)
│   ├── TypstCompiler.swift    runs the bundled `typst compile`, returns PDF or error; reads the e-invoice XML
│   ├── FacturX.swift          adds the Factur-X XMP metadata to invoice PDFs (incremental update)
│   ├── PDFPreview.swift       PDFKit view, keeps the current page on refresh
│   └── Template.swift         built-in templates and the user's own templates
├── Resources/
│   ├── Info.plist             app identity, .typ document type
│   ├── AppIcon.icns / .png    app icon
│   ├── Templates/*.typ        the templates themselves (plain Typst)
│   └── Library/flura-rechnung.typ  invoice layout, sums and e-invoice XML (CII), imported by the invoice template
├── scripts/
│   ├── fetch_typst.sh         downloads Typst, verifies SHA-256, makes a universal binary
│   ├── build_app.sh           builds build/Flura.app and signs it ad hoc
│   └── build_dmg.sh           packs build/Flura.dmg
└── docs/ARCHITECTURE.md       this file
```

## Flow

1. The user types in `EditorView` → `FluraDocument.text` changes.
2. `PreviewModel` waits 0.4 s, then asks `TypstCompiler` for a PDF.
3. `TypstCompiler` writes the text to a private temp folder and runs
   `Contents/Resources/typst compile --root / --diagnostic-format short dokument.typ dokument.pdf`
   on a background queue. `--root /` allows pictures by their full path. The files from
   `Resources/Library` are copied next to `dokument.typ`, so templates can import them.
4. Success → `PDFPreview` shows the new PDF. Error → the last good PDF stays and
   Typst's message is shown at the bottom.

## Design decisions

- **Typst as an external process, not a library.** Typst is written in Rust. Calling the
  official, unmodified command line program keeps Flura simple and lets anyone update Typst
  by changing one version number in `scripts/fetch_typst.sh`.
- **Plain text documents.** No proprietary format, readable in any editor, diff-able in Git.
- **No network access.** Flura works fully offline and sends nothing anywhere.
- **Code in English, user interface in German.** So developers everywhere can read it.

## Invoices and e-invoices

1. The invoice template only holds data and calls `rechnung` from `Resources/Library/flura-rechnung.typ`.
2. `flura-rechnung.typ` computes everything with Typst `decimal` (never floats), each line rounded
   to cents, VAT per rate. It draws the invoice, builds the CII XML (EN 16931, or XRechnung 3.0 when a
   Leitweg-ID is set), attaches it as `factur-x.xml` (`pdf.attach`, relationship "alternative") and
   exposes it as `metadata <flura-erechnung>`.
3. `TypstCompiler` compiles documents that import `flura-rechnung.typ` with `--pdf-standard a-3b`.
4. Typst cannot write custom XMP, so `FacturX.swift` appends an incremental update: a new XMP stream
   with the `fx:` extension schema and values, a new catalog pointing to it, xref and trailer with `/Prev`.
   The profile comes from the document keywords ("Factur-X-Profil EN 16931" / "XRECHNUNG").
5. "E-Rechnung (XML)" runs `typst eval 'query(<flura-erechnung>).first().value.xml'`.

Checked with [Mustang](https://www.mustangproject.org) CLI 2.27.0 (`--action validate`): PDF/A-3b, EN 16931 and
XRechnung valid, no warnings, for: the template invoice, small business (§ 19 UStG) without delivery date and with
special characters, mixed 19 % / 7 % with decimal quantities and VAT id, XRechnung with Leitweg-ID (PDF and XML), with logo.

## Adding a template

Put `name.typ` into `Resources/Templates/` and add one line to `Template.builtIn` in `Template.swift`.
Users can also add own templates without programming ("Als eigene Vorlage sichern …").

## Ideas for later

- Images relative to a saved document (today: full path)
- Credit notes / cancellations, other currencies and VAT rates in the invoice library
- "New version available" hint (GitHub Releases API)
- Syntax colouring in the editor
- Windows/Linux version
