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
                    ForEach(Template.all) { template in
                        Button(template.name) {
                            templateToApply = template
                            showTemplateDialog = true
                        }
                    }
                } label: {
                    Label("Vorlage", systemImage: "doc.on.doc")
                        .labelStyle(.titleAndIcon)
                }
                .help("Text durch eine fertige Vorlage ersetzen")
            }
            ToolbarItem {
                Button(action: exportPDF) {
                    // Text next to the icon, so nobody has to guess what the button does.
                    Label("PDF speichern", systemImage: "square.and.arrow.down")
                        .labelStyle(.titleAndIcon)
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
                .disabled(preview.pdfData == nil)
                .help("Das fertige PDF speichern")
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

    private func exportPDF() {
        guard let data = preview.pdfData else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = "Dokument.pdf"
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try data.write(to: url)
        } catch {
            NSAlert(error: error).runModal()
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
