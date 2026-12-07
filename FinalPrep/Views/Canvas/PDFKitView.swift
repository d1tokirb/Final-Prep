import PDFKit
import SwiftUI
import UIKit

enum BundledPDF {
    static func url(_ name: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: "pdf")
            ?? Bundle.main.url(forResource: name, withExtension: "pdf", subdirectory: "Resources")
    }

    static func document(_ name: String) -> PDFDocument? {
        url(name).flatMap { PDFDocument(url: $0) }
    }
}

/// Shows a bundled PDF scrolled to a problem.
struct PDFKitView: UIViewRepresentable {
    let fileName: String
    let spot: PDFSpot

    func makeUIView(context: Context) -> SpotPDFView {
        let view = SpotPDFView()
        view.document = BundledPDF.document(fileName)
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.autoScales = true
        view.backgroundColor = .secondarySystemBackground
        view.pendingSpot = spot
        return view
    }

    func updateUIView(_ view: SpotPDFView, context: Context) {
        if view.shownSpot != spot { view.pendingSpot = spot; view.setNeedsLayout() }
    }
}

final class SpotPDFView: PDFView {
    var pendingSpot: PDFSpot?
    private(set) var shownSpot: PDFSpot?

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let spot = pendingSpot, bounds.width > 0, document != nil else { return }
        pendingSpot = nil
        // Wait one runloop so autoScales has applied the fitted scale.
        DispatchQueue.main.async { [weak self] in self?.scroll(to: spot) }
    }

    func scroll(to spot: PDFSpot) {
        guard let page = document?.page(at: spot.pageIndex) else { return }
        let box = page.bounds(for: .mediaBox)
        // PDF space starts at the bottom; leave a little headroom above the problem number.
        let point = CGPoint(x: box.minX, y: box.maxY - max(0, spot.top - 14))
        go(to: PDFDestination(page: page, at: point))
        shownSpot = spot
    }
}

/// Explains a missing PDF instead of showing a blank pane.
struct MissingPDFView: View {
    let fileName: String

    var body: some View {
        ContentUnavailableView("\(fileName).pdf is missing",
                               systemImage: "doc.questionmark",
                               description: Text("Add it to the FinalPrep/Resources folder in Xcode and rebuild."))
    }
}

struct PDFPane: View {
    let fileName: String
    let spot: PDFSpot

    var body: some View {
        if BundledPDF.url(fileName) != nil {
            PDFKitView(fileName: fileName, spot: spot)
        } else {
            MissingPDFView(fileName: fileName)
        }
    }
}
