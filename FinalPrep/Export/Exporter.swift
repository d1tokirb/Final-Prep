import PencilKit
import UIKit

enum ExportError: LocalizedError {
    case nothingToExport

    var errorDescription: String? {
        switch self {
        case .nothingToExport: "Nothing has been worked on this day yet."
        }
    }
}

/// Renders canvases to PNG and whole days to PDF for sharing.
@MainActor
enum Exporter {
    private static let margin: CGFloat = 40

    /// Renders ink on white with light traits so dark-mode ink colors are not inverted.
    static func image(of drawing: PKDrawing, in rect: CGRect, scale: CGFloat = 2) -> UIImage {
        var image = UIImage()
        UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
            image = drawing.image(from: rect, scale: scale)
        }
        return image
    }

    /// The area worth exporting: from the canvas origin to just past the ink.
    static func contentRect(of drawing: PKDrawing, minWidth: CGFloat = 900, minHeight: CGFloat = 500) -> CGRect {
        guard !drawing.strokes.isEmpty else { return CGRect(x: 0, y: 0, width: minWidth, height: minHeight) }
        let bounds = drawing.bounds
        return CGRect(x: 0, y: 0,
                      width: max(minWidth, bounds.maxX + margin),
                      height: max(minHeight, bounds.maxY + margin))
    }

    private static func fileURL(_ name: String) -> URL {
        let safe = name.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: " ", with: "-")
        return FileManager.default.temporaryDirectory.appendingPathComponent(safe)
    }

    // MARK: PNG

    static func problemPNG(ref: Attempt.Ref, store: StudyStore) throws -> URL {
        let drawing = store.drawing(for: ref.id)
        let attempt = store.attempt(ref)
        let rect = contentRect(of: drawing)
        let header: CGFloat = 96
        let size = CGSize(width: rect.width, height: rect.height + header)
        let ink = image(of: drawing, in: rect)

        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let png = UIGraphicsImageRenderer(size: size, format: format).pngData { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let title = NSAttributedString(string: "Problem \(ref.problem)", attributes: [
                .font: UIFont.systemFont(ofSize: 34, weight: .bold),
                .foregroundColor: UIColor.black,
            ])
            title.draw(at: CGPoint(x: 24, y: 18))
            var subtitle = "\(dayTitle(ref.dayID)) · \(ref.section.title)"
            if let status = attempt.status { subtitle += " · \(status.title)" }
            NSAttributedString(string: subtitle, attributes: [
                .font: UIFont.systemFont(ofSize: 17, weight: .medium),
                .foregroundColor: UIColor.darkGray,
            ]).draw(at: CGPoint(x: 26, y: 62))
            ink.draw(in: CGRect(x: 0, y: header, width: rect.width, height: rect.height))
        }
        let url = fileURL("FinalPrep-Problem-\(ref.problem)-\(dayTitle(ref.dayID)).png")
        try png.write(to: url, options: .atomic)
        return url
    }

    // MARK: Day PDF

    static func dayPDF(day: StudyDay, store: StudyStore) throws -> URL {
        let worked = store.items(for: day).map { store.attempt($0) }.filter(\.isWorked)
        let entries = store.errorEntries(for: day.id)
        guard !worked.isEmpty || !entries.isEmpty else { throw ExportError.nothingToExport }

        let page = CGRect(x: 0, y: 0, width: 612, height: 792)
        let inset: CGFloat = 36
        let renderer = UIGraphicsPDFRenderer(bounds: page)
        let data = renderer.pdfData { context in
            for attempt in worked {
                context.beginPage()
                var y = inset
                y = drawText("Problem \(attempt.problem)", at: y, width: page.width - inset * 2, x: inset,
                             font: .systemFont(ofSize: 26, weight: .bold))
                var meta = "\(day.shortTitle) · \(attempt.section.title) · Status: \(attempt.status?.title ?? "Not marked")"
                let parts = ProblemRef(attempt.problem).checklistParts
                if !parts.isEmpty {
                    let done = parts.filter { attempt.partsDone.contains($0) }
                    meta += " · Parts done: \(done.isEmpty ? "none" : done.joined(separator: ", "))"
                }
                y = drawText(meta, at: y + 4, width: page.width - inset * 2, x: inset,
                             font: .systemFont(ofSize: 12), color: .darkGray)
                y += 10
                UIColor.lightGray.setStroke()
                UIBezierPath(rect: CGRect(x: inset, y: y, width: page.width - inset * 2, height: 0.5)).stroke()
                y += 10

                let drawing = store.drawing(for: attempt.id)
                if drawing.strokes.isEmpty {
                    _ = drawText("No ink on this canvas.", at: y, width: page.width - inset * 2, x: inset,
                                 font: .italicSystemFont(ofSize: 13), color: .gray)
                } else {
                    let rect = contentRect(of: drawing)
                    let ink = image(of: drawing, in: rect)
                    let box = CGRect(x: inset, y: y, width: page.width - inset * 2, height: page.height - y - inset)
                    ink.draw(in: aspectFit(rect.size, in: box))
                }
            }

            guard !entries.isEmpty else { return }
            context.beginPage()
            var y = drawText("Error log · \(day.shortTitle)", at: inset, width: page.width - inset * 2, x: inset,
                             font: .systemFont(ofSize: 26, weight: .bold)) + 12
            for entry in entries {
                let sketch = entry.hasSketch ? store.drawing(for: StudyStore.sketchKey(entry.id)) : PKDrawing()
                let sketchHeight: CGFloat = sketch.strokes.isEmpty ? 0 : 180
                let needed = 120 + sketchHeight
                if y + needed > page.height - inset {
                    context.beginPage()
                    y = inset
                }
                let width = page.width - inset * 2
                y = drawText("Problem \(entry.problem)", at: y, width: width, x: inset,
                             font: .systemFont(ofSize: 17, weight: .bold))
                y = drawText("What I did", at: y + 6, width: width, x: inset,
                             font: .systemFont(ofSize: 11, weight: .semibold), color: .darkGray)
                y = drawText(entry.whatIDid.isEmpty ? "—" : entry.whatIDid, at: y + 2, width: width, x: inset,
                             font: .systemFont(ofSize: 13))
                y = drawText("The rule that fixes it", at: y + 6, width: width, x: inset,
                             font: .systemFont(ofSize: 11, weight: .semibold), color: .darkGray)
                y = drawText(entry.fixRule.isEmpty ? "—" : entry.fixRule, at: y + 2, width: width, x: inset,
                             font: .systemFont(ofSize: 13))
                if sketchHeight > 0 {
                    let rect = contentRect(of: sketch, minWidth: 400, minHeight: 200)
                    let box = CGRect(x: inset, y: y + 8, width: width, height: sketchHeight)
                    image(of: sketch, in: rect).draw(in: aspectFit(rect.size, in: box, alignLeft: true))
                    y += sketchHeight + 8
                }
                y += 22
            }
        }
        let url = fileURL("FinalPrep-\(day.shortTitle).pdf")
        try data.write(to: url, options: .atomic)
        return url
    }

    // MARK: Helpers

    private static func dayTitle(_ dayID: String) -> String { Schedule.day(dayID)?.shortTitle ?? dayID }

    /// Draws wrapped text and returns the y just below it.
    @discardableResult
    private static func drawText(_ text: String, at y: CGFloat, width: CGFloat, x: CGFloat,
                                 font: UIFont, color: UIColor = .black) -> CGFloat {
        let string = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
        let bounds = string.boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude),
                                         options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        string.draw(with: CGRect(x: x, y: y, width: width, height: ceil(bounds.height)),
                    options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        return y + ceil(bounds.height)
    }

    private static func aspectFit(_ size: CGSize, in box: CGRect, alignLeft: Bool = false) -> CGRect {
        guard size.width > 0, size.height > 0 else { return box }
        let scale = min(box.width / size.width, box.height / size.height, 1)
        let fitted = CGSize(width: size.width * scale, height: size.height * scale)
        let x = alignLeft ? box.minX : box.minX + (box.width - fitted.width) / 2
        return CGRect(origin: CGPoint(x: x, y: box.minY), size: fitted)
    }
}
