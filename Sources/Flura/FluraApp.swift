// FluraApp.swift
// Entry point. Flura is a document-based app: every window is one .typ file.
// macOS gives us New, Open, Save, Recent Files and Autosave for free through DocumentGroup.

import SwiftUI

@main
struct FluraApp: App {
    var body: some Scene {
        DocumentGroup(newDocument: FluraDocument()) { file in
            EditorView(document: file.$document)
        }
    }
}
