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
│   ├── TypstCompiler.swift    runs the bundled `typst compile`, returns PDF or error
│   ├── PDFPreview.swift       PDFKit view, keeps the current page on refresh
│   └── Template.swift         list of templates in the "Vorlage" menu
├── Resources/
│   ├── Info.plist             app identity, .typ document type
│   ├── AppIcon.icns / .png    app icon
│   └── Templates/*.typ        the templates themselves (plain Typst)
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
   `Contents/Resources/typst compile --diagnostic-format short dokument.typ dokument.pdf`
   on a background queue.
4. Success → `PDFPreview` shows the new PDF. Error → the last good PDF stays and
   Typst's message is shown at the bottom.

## Design decisions

- **Typst as an external process, not a library.** Typst is written in Rust. Calling the
  official, unmodified command line program keeps Flura simple and lets anyone update Typst
  by changing one version number in `scripts/fetch_typst.sh`.
- **Plain text documents.** No proprietary format, readable in any editor, diff-able in Git.
- **No network access.** Flura works fully offline and sends nothing anywhere.
- **Code in English, user interface in German.** So developers everywhere can read it.

## Adding a template

Put `name.typ` into `Resources/Templates/` and add one line to `Template.all` in `Template.swift`.

## Ideas for later

- Images next to a saved document (compile in the document's folder)
- "New version available" hint (GitHub Releases API)
- Syntax colouring in the editor
- Windows/Linux version
