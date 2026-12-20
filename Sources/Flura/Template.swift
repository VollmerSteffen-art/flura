// Template.swift
// Ready-made starting points (letter, report, invoice ...) and the user's own templates.
//
// Built-in templates are ordinary .typ files in Resources/Templates. To add one:
//   1. put a new .typ file into Resources/Templates
//   2. add a line to `Template.builtIn` below
// Own templates are .typ files in ~/Library/Application Support/Flura/Vorlagen.
// Users create them with "Vorlage > Als eigene Vorlage sichern …", no programming needed.

import Foundation

struct Template: Identifiable, Hashable {
    /// Built-in: file name without ".typ" inside Resources/Templates. Own: full path.
    let id: String
    /// Name shown in the "Vorlage" menu.
    let name: String
    /// Set for the user's own templates.
    let fileURL: URL?

    init(id: String, name: String, fileURL: URL? = nil) {
        self.id = id
        self.name = name
        self.fileURL = fileURL
    }

    static let welcome = Template(id: "willkommen", name: "Willkommen")

    /// Built-in templates in menu order.
    static let builtIn: [Template] = [
        welcome,
        Template(id: "brief", name: "Brief"),
        Template(id: "rechnung", name: "Rechnung (mit E-Rechnung)"),
        Template(id: "bericht", name: "Bericht"),
        Template(id: "handout", name: "Handout"),
        Template(id: "leer", name: "Leeres Blatt"),
    ]

    /// The Typst source of the template.
    var source: String {
        if let fileURL {
            return (try? String(contentsOf: fileURL, encoding: .utf8)) ?? "= \(name)\n\nVorlage konnte nicht gelesen werden.\n"
        }
        guard let url = Bundle.main.url(forResource: id, withExtension: "typ", subdirectory: "Templates"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            // Happens only when the app is started without its resources (e.g. plain `swift run`).
            return "= \(name)\n\nVorlage nicht gefunden. Bitte Flura mit ./scripts/build_app.sh bauen.\n"
        }
        return text
    }

    // MARK: - own templates

    /// ~/Library/Application Support/Flura/Vorlagen (created on demand).
    static var userFolder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let folder = base.appendingPathComponent("Flura/Vorlagen", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// The user's own templates, sorted by name.
    static func userTemplates() -> [Template] {
        let files = (try? FileManager.default.contentsOfDirectory(at: userFolder, includingPropertiesForKeys: nil)) ?? []
        return files
            .filter { $0.pathExtension == "typ" }
            .map { Template(id: $0.path, name: $0.deletingPathExtension().lastPathComponent, fileURL: $0) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Saves `text` as an own template. Characters that are not allowed in file names are replaced.
    @discardableResult
    static func saveUserTemplate(name: String, text: String) throws -> URL {
        let cleaned = name
            .components(separatedBy: CharacterSet(charactersIn: "/:\\"))
            .joined(separator: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let url = userFolder.appendingPathComponent((cleaned.isEmpty ? "Eigene Vorlage" : cleaned) + ".typ")
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url
    }
}
