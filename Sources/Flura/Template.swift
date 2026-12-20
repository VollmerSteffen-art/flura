// Template.swift
// Ready-made starting points (letter, report, handout ...).
// Each template is an ordinary .typ file in Resources/Templates. To add one:
//   1. put a new .typ file into Resources/Templates
//   2. add a line to `Template.all` below
// Nothing else is needed.

import Foundation

struct Template: Identifiable, Hashable {
    /// File name without ".typ" inside Resources/Templates.
    let id: String
    /// Name shown in the "Vorlage" menu.
    let name: String

    static let welcome = Template(id: "willkommen", name: "Willkommen")

    /// All templates in menu order.
    static let all: [Template] = [
        welcome,
        Template(id: "brief", name: "Brief"),
        Template(id: "bericht", name: "Bericht"),
        Template(id: "handout", name: "Handout"),
        Template(id: "leer", name: "Leeres Blatt"),
    ]

    /// The Typst source of the template, read from the app bundle.
    var source: String {
        guard let url = Bundle.main.url(forResource: id, withExtension: "typ", subdirectory: "Templates"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            // Happens only when the app is started without its resources (e.g. plain `swift run`).
            return "= \(name)\n\nVorlage nicht gefunden. Bitte Flura mit ./scripts/build_app.sh bauen.\n"
        }
        return text
    }
}
