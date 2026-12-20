// FluraDocument.swift
// The document model: a Flura document is nothing but plain UTF-8 text in Typst syntax.
// That is the whole point of Flura – no zipped XML, just text that people, Git and AI can read.

import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    /// Typst source file (*.typ). Declared in Resources/Info.plist.
    static let typstSource = UTType(exportedAs: "de.flurakio.flura.typst", conformingTo: .plainText)
}

struct FluraDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.typstSource, .plainText] }
    static var writableContentTypes: [UTType] { [.typstSource] }

    /// The complete Typst source of the document.
    var text: String

    /// A new, empty window starts with the welcome template.
    init(text: String = Template.welcome.source) {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let text = String(data: data, encoding: .utf8) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.text = text
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}
