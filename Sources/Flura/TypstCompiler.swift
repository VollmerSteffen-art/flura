// TypstCompiler.swift
// Turns Typst text into PDF data by running the Typst command line program.
// Flura ships its own copy of Typst inside the app (Contents/Resources/typst),
// so users do not have to install anything.

import Foundation

enum TypstError: LocalizedError {
    case notFound
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .notFound:
            return "Typst wurde nicht gefunden. Die App ist unvollständig gebaut (siehe README)."
        case .failed(let message):
            return message.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }
}

/// Only immutable properties, so it is safe to use from the background queue.
final class TypstCompiler: @unchecked Sendable {
    /// One private working folder per app run, removed by macOS with the temp folder.
    private let workDirectory: URL
    /// Typst runs one at a time; this queue keeps the user interface responsive meanwhile.
    private let queue = DispatchQueue(label: "de.flurakio.flura.typst")

    init() {
        workDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("Flura-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: workDirectory, withIntermediateDirectories: true)
        // Libraries the templates import (e.g. flura-rechnung.typ) must sit next to the document.
        if let library = Bundle.main.url(forResource: "Library", withExtension: nil) {
            for file in (try? FileManager.default.contentsOfDirectory(at: library, includingPropertiesForKeys: nil)) ?? [] {
                try? FileManager.default.copyItem(at: file, to: workDirectory.appendingPathComponent(file.lastPathComponent))
            }
        }
    }

    /// Where the Typst program is. Inside the app first, then a developer's Homebrew install.
    static func typstExecutable() -> URL? {
        let fileManager = FileManager.default
        if let bundled = Bundle.main.url(forResource: "typst", withExtension: nil),
           fileManager.isExecutableFile(atPath: bundled.path) {
            return bundled
        }
        for path in ["/opt/homebrew/bin/typst", "/usr/local/bin/typst"]
        where fileManager.isExecutableFile(atPath: path) {
            return URL(fileURLWithPath: path)
        }
        return nil
    }

    /// Compiles `source` and returns the finished PDF, or throws Typst's error message.
    func compile(_ source: String) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            queue.async {
                continuation.resume(with: Result { try self.compileNow(source) })
            }
        }
    }

    private func compileNow(_ source: String) throws -> Data {
        guard let typst = Self.typstExecutable() else { throw TypstError.notFound }

        let input = workDirectory.appendingPathComponent("dokument.typ")
        let output = workDirectory.appendingPathComponent("dokument.pdf")
        try source.write(to: input, atomically: true, encoding: .utf8)
        try? FileManager.default.removeItem(at: output)

        // "--root /" lets documents use pictures from anywhere on the Mac by their full path.
        var arguments = ["compile", "--root", "/", "--diagnostic-format", "short"]
        let invoice = FacturX.isInvoice(source)
        if invoice {
            // ZUGFeRD needs PDF/A-3: archive format that allows the attached XML invoice.
            arguments += ["--pdf-standard", "a-3b"]
        }
        _ = try run(typst, arguments + [input.path, output.path], input: input)
        let pdf = try Data(contentsOf: output)
        return invoice ? try FacturX.addFacturXMetadata(to: pdf) : pdf
    }

    /// The e-invoice XML of an invoice document (the same XML that is inside the PDF).
    func eInvoiceXML(_ source: String) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            queue.async {
                continuation.resume(with: Result {
                    guard let typst = Self.typstExecutable() else { throw TypstError.notFound }
                    let input = self.workDirectory.appendingPathComponent("dokument.typ")
                    try source.write(to: input, atomically: true, encoding: .utf8)
                    let json = try self.run(typst, ["eval", "--root", "/", "--in", input.path,
                                                    "query(<flura-erechnung>).first().value.xml"], input: input)
                    guard let xml = try JSONSerialization.jsonObject(with: json, options: [.fragmentsAllowed]) as? String else {
                        throw TypstError.failed("Keine E-Rechnung im Dokument gefunden.")
                    }
                    return xml
                })
            }
        }
    }

    /// Runs Typst, returns standard output, throws its error message in friendly form.
    private func run(_ typst: URL, _ arguments: [String], input: URL) throws -> Data {
        let process = Process()
        process.executableURL = typst
        process.arguments = arguments
        let errorPipe = Pipe()
        let outputPipe = Pipe()
        process.standardError = errorPipe
        process.standardOutput = outputPipe

        try process.run()
        // Read both pipes; stdout first is fine because Typst writes errors only at the end.
        let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            // Show "dokument.typ:3:5: error ..." as "Zeile 3: error ..." – friendlier for non-developers.
            let raw = String(decoding: errorData, as: UTF8.self)
            let friendly = raw
                .replacingOccurrences(of: input.path + ":", with: "Zeile ")
                .replacingOccurrences(of: "error: assertion failed: ", with: "")
                // Messages from the invoice library are meant for the user, its line numbers are not.
                .replacingOccurrences(of: #"flura-rechnung\.typ:\d+:\d+: (error: )?"#, with: "", options: .regularExpression)
            throw TypstError.failed(friendly)
        }
        return outputData
    }
}
