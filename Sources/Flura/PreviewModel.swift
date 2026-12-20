// PreviewModel.swift
// Keeps the PDF preview up to date while the user types.
// Waits a short moment after the last key press (debounce) so Typst does not run on every letter.

import Foundation

@MainActor
final class PreviewModel: ObservableObject {
    /// The last PDF that compiled without errors. Stays visible while there is an error.
    @Published private(set) var pdfData: Data?
    /// Typst's error message, or nil when everything is fine.
    @Published private(set) var errorMessage: String?

    private let compiler = TypstCompiler()
    private var pendingTask: Task<Void, Never>?
    private let delay: UInt64 = 400_000_000 // 0.4 seconds

    func scheduleUpdate(for source: String) {
        pendingTask?.cancel()
        pendingTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: self.delay)
            if Task.isCancelled { return }
            do {
                let data = try await self.compiler.compile(source)
                if Task.isCancelled { return }
                self.pdfData = data
                self.errorMessage = nil
            } catch {
                if Task.isCancelled { return }
                self.errorMessage = error.localizedDescription
            }
        }
    }
}
