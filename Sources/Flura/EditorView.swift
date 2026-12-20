// EditorView.swift
// One document window: text on the left, live PDF on the right, toolbar on top.

import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct EditorView: View {
    @Binding var document: FluraDocument
    @StateObject private var preview = PreviewModel()
    @State private var templateToApply: Template?
    @State private var showTemplateDialog = false
    @State private var userTemplates = Template.userTemplates()

    private var isInvoice: Bool { FacturX.isInvoice(document.text) }

    var body: some View {
        HSplitView {
            TextEditor(text: $document.text)
                .font(.system(size: 14, design: .monospaced))
                .frame(minWidth: 320)

            ZStack(alignment: .bottom) {
                PDFPreview(data: preview.pdfData)
                if let message = preview.errorMessage {
                    ErrorBanner(message: message)
                }
            }
            .frame(minWidth: 320)
        }
        .frame(minWidth: 800, minHeight: 500)
        .toolbar {
            ToolbarItem {
                Menu {
                    ForEach(Template.builtIn) { template in
                        Button(template.name) { ask(template) }
                    }
                    if !userTemplates.isEmpty {
                        Divider()
                        Section("Eigene Vorlagen") {
                            ForEach(userTemplates) { template in
                                Button(template.name) { ask(template) }
                            }
                        }
                    }
                    Divider()
                    Button("Als eigene Vorlage sichern …", action: saveAsTemplate)
                    Button("Ordner mit eigenen Vorlagen öffnen") {
                        NSWorkspace.shared.open(Template.userFolder)
                    }
                } label: {
                    Label("Vorlage", systemImage: "doc.on.doc")
                        .labelStyle(.titleAndIcon)
                }
                .help("Text durch eine Vorlage ersetzen oder eigene Vorlage sichern")
            }
            ToolbarItem {
                Button(action: insertImage) {
                    Label("Bild einfügen", systemImage: "photo")
                        .labelStyle(.titleAndIcon)
                }
                .help("Ein Bild oder Logo vom Mac in den Text einfügen")
            }
            ToolbarItem {
                Button(action: exportPDF) {
                    // Text next to the icon, so nobody has to guess what the button does.
                    Label("PDF speichern", systemImage: "square.and.arrow.down")
                        .labelStyle(.titleAndIcon)
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
                .disabled(preview.pdfData == nil)
                .help(isInvoice ? "Rechnung als PDF speichern, die E-Rechnung (ZUGFeRD) steckt darin"
                                : "Das fertige PDF speichern")
            }
            if isInvoice {
                ToolbarItem {
                    Button(action: exportXML) {
                        Label("E-Rechnung (XML)", systemImage: "doc.badge.gearshape")
                            .labelStyle(.titleAndIcon)
                    }
                    .disabled(preview.pdfData == nil || preview.errorMessage != nil)
                    .help("Nur die E-Rechnung als XML-Datei speichern (mit Leitweg-ID: XRechnung)")
                }
            }
        }
        .onAppear { preview.scheduleUpdate(for: document.text) }
        .onChange(of: document.text) { newText in preview.scheduleUpdate(for: newText) }
        .confirmationDialog(
            "Vorlage „\(templateToApply?.name ?? "")“ verwenden?",
            isPresented: $showTemplateDialog,
            presenting: templateToApply
        ) { template in
            Button("Text ersetzen", role: .destructive) { document.text = template.source }
        } message: { _ in
            Text("Der jetzige Text wird ersetzt. Mit ⌘Z lässt sich das rückgängig machen.")
        }
    }

    private func ask(_ template: Template) {
        templateToApply = template
        showTemplateDialog = true
    }

    private func exportPDF() {
        guard let data = preview.pdfData else { return }
        save(data, type: .pdf, suggestedName: isInvoice ? "Rechnung.pdf" : "Dokument.pdf")
    }

    private func exportXML() {
        let source = document.text
        Task {
            do {
                let xml = try await preview.compiler.eInvoiceXML(source)
                save(Data(xml.utf8), type: .xml, suggestedName: "E-Rechnung.xml")
            } catch {
                NSAlert(error: error).runModal()
            }
        }
    }

    private func save(_ data: Data, type: UTType, suggestedName: String) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [type]
        panel.nameFieldStringValue = suggestedName
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try data.write(to: url)
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    /// Asks for a name and stores the current text as an own template.
    private func saveAsTemplate() {
        let alert = NSAlert()
        alert.messageText = "Als eigene Vorlage sichern"
        alert.informativeText = "Der jetzige Text wird als Vorlage gespeichert und steht danach im Menü „Vorlage“."
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
        field.placeholderString = "Name, z. B. Meine Rechnung"
        alert.accessoryView = field
        alert.addButton(withTitle: "Sichern")
        alert.addButton(withTitle: "Abbrechen")
        alert.window.initialFirstResponder = field
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        do {
            try Template.saveUserTemplate(name: field.stringValue, text: document.text)
            userTemplates = Template.userTemplates()
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    /// Lets the user pick a picture and inserts `#image("...")` where the cursor is.
    private func insertImage() {
        // Remember the cursor before the dialog takes the focus.
        let cursor = (NSApp.keyWindow?.firstResponder as? NSTextView)?.selectedRange()
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .svg, .gif, .webP]
        panel.allowsMultipleSelection = false
        panel.message = "Bild oder Logo auswählen. Es bleibt an seinem Platz, Flura merkt sich nur den Pfad."
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let path = url.path.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
        let snippet = "#image(\"\(path)\", width: 40%)\n"
        // Change the document itself (not the text view), so the binding, undo and saving see it.
        let text = document.text as NSString
        if let cursor, cursor.location != NSNotFound, NSMaxRange(cursor) <= text.length {
            document.text = text.replacingCharacters(in: cursor, with: snippet)
        } else {
            document.text += (document.text.hasSuffix("\n") ? "" : "\n") + snippet
        }
    }
}

/// Typst's error message at the bottom of the preview.
private struct ErrorBanner: View {
    let message: String

    var body: some View {
        ScrollView {
            Text(message)
                .font(.system(size: 12, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
        }
        .frame(maxHeight: 120)
        .background(Color(red: 0.04, green: 0.12, blue: 0.29).opacity(0.92)) // Flura navy
        .foregroundColor(.white)
    }
}
