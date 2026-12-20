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

        let process = Process()
        process.executableURL = typst
        process.arguments = ["compile", "--diagnostic-format", "short", input.path, output.path]
        let errorPipe = Pipe()
        process.standardError = errorPipe
        process.standardOutput = FileHandle.nullDevice

        try process.run()
        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            // Show "dokument.typ:3:5: error ..." as "Zeile 3: error ..." – friendlier for non-developers.
            let raw = String(decoding: errorData, as: UTF8.self)
            let friendly = raw.replacingOccurrences(of: input.path + ":", with: "Zeile ")
            throw TypstError.failed(friendly)
        }
        return try Data(contentsOf: output)
    }
}
