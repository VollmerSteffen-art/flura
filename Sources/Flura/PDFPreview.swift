// PDFPreview.swift
// Shows PDF data with Apple's PDFKit and keeps the current page when the PDF is refreshed.

import PDFKit
import SwiftUI

struct PDFPreview: NSViewRepresentable {
    let data: Data?

    func makeNSView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.backgroundColor = .windowBackgroundColor
        return view
    }

    func updateNSView(_ view: PDFView, context: Context) {
        guard context.coordinator.lastData != data else { return }
        context.coordinator.lastData = data

        // Remember the page the user is looking at, so the preview does not jump back to page 1.
        let pageIndex = view.currentPage.flatMap { view.document?.index(for: $0) } ?? 0
        view.document = data.flatMap { PDFDocument(data: $0) }
        if let document = view.document, document.pageCount > 0,
           let page = document.page(at: min(pageIndex, document.pageCount - 1)) {
            view.go(to: page)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var lastData: Data?
    }
}
