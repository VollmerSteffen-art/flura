# Changelog

## 0.2.0 – 2026-12-20

- New template "Rechnung (mit E-Rechnung)": sums and VAT (19 % / 7 %, small business § 19 UStG) are computed with exact decimals
- E-invoice inside the PDF: ZUGFeRD / Factur-X, profile EN 16931, PDF/A-3b; with a Leitweg-ID the profile XRECHNUNG (XRechnung 3.0, CII)
- Button "E-Rechnung (XML)" saves the e-invoice as a separate XML file
- Own templates: "Als eigene Vorlage sichern …", stored in ~/Library/Application Support/Flura/Vorlagen
- Button "Bild einfügen": pictures and logos from anywhere on the Mac (Typst runs with --root /)
- Clearer error messages for invoice input
- Checked with Mustang 2.27.0 (PDF/A-3b, EN 16931, XRechnung): valid, no warnings, for the test invoices in docs/ARCHITECTURE.md

## 0.1.0 – 2026-12-20

First version.

- Write Typst text, live PDF preview
- Templates: Willkommen, Brief, Bericht, Handout, Leeres Blatt
- Typst error messages with line number
- Save the finished PDF
- Bundled Typst 0.15.1 (Apple Silicon + Intel)
