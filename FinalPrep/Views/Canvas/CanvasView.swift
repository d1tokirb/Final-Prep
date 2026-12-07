import PencilKit
import SwiftUI
import UIKit

/// A white, vertically growing PencilKit canvas with the system tool picker.
struct CanvasView: UIViewRepresentable {
    let initialDrawing: PKDrawing
    let pencilOnly: Bool
    var minimumHeight: CGFloat = 2400
    let onChange: (PKDrawing) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onChange: onChange) }

    func makeUIView(context: Context) -> GrowingCanvasView {
        let canvas = GrowingCanvasView()
        canvas.minimumHeight = minimumHeight
        canvas.drawing = initialDrawing
        canvas.delegate = context.coordinator
        // Ink stays readable in Dark Mode because the sheet is always white and light-styled.
        canvas.overrideUserInterfaceStyle = .light
        canvas.backgroundColor = .white
        canvas.isOpaque = true
        canvas.drawingPolicy = pencilOnly ? .pencilOnly : .anyInput
        canvas.tool = PKInkingTool(.pen, color: .black, width: 3)
        canvas.alwaysBounceVertical = true
        canvas.minimumZoomScale = 1
        canvas.maximumZoomScale = 1
        context.coordinator.attach(canvas)
        return canvas
    }

    func updateUIView(_ canvas: GrowingCanvasView, context: Context) {
        context.coordinator.onChange = onChange
        let policy: PKCanvasViewDrawingPolicy = pencilOnly ? .pencilOnly : .anyInput
        if canvas.drawingPolicy != policy { canvas.drawingPolicy = policy }
        canvas.minimumHeight = minimumHeight
    }

    static func dismantleUIView(_ canvas: GrowingCanvasView, coordinator: Coordinator) {
        coordinator.flush()
        coordinator.detach()
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var onChange: (PKDrawing) -> Void
        private let toolPicker = PKToolPicker()
        private weak var canvas: GrowingCanvasView?
        private var pendingSave: DispatchWorkItem?
        private var resignObserver: NSObjectProtocol?

        init(onChange: @escaping (PKDrawing) -> Void) {
            self.onChange = onChange
            super.init()
            toolPicker.colorUserInterfaceStyle = .light
        }

        func attach(_ canvas: GrowingCanvasView) {
            self.canvas = canvas
            toolPicker.addObserver(canvas)
            toolPicker.setVisible(true, forFirstResponder: canvas)
            DispatchQueue.main.async { canvas.becomeFirstResponder() }
            resignObserver = NotificationCenter.default.addObserver(
                forName: UIApplication.willResignActiveNotification, object: nil, queue: .main
            ) { [weak self] _ in
                self?.flush()
            }
        }

        func detach() {
            if let canvas {
                toolPicker.setVisible(false, forFirstResponder: canvas)
                toolPicker.removeObserver(canvas)
                canvas.resignFirstResponder()
            }
            if let resignObserver { NotificationCenter.default.removeObserver(resignObserver) }
            resignObserver = nil
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            (canvasView as? GrowingCanvasView)?.updateContentSize()
            pendingSave?.cancel()
            let work = DispatchWorkItem { [weak self, weak canvasView] in
                guard let self, let canvasView else { return }
                self.pendingSave = nil
                self.onChange(canvasView.drawing)
            }
            pendingSave = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
        }

        /// Saves immediately if a debounced save is waiting.
        func flush() {
            guard let work = pendingSave, let canvas else { return }
            work.cancel()
            pendingSave = nil
            onChange(canvas.drawing)
        }
    }
}

/// Grows its scrollable height so there is always room below the last stroke.
final class GrowingCanvasView: PKCanvasView {
    var minimumHeight: CGFloat = 2400 {
        didSet { if oldValue != minimumHeight { updateContentSize() } }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateContentSize()
    }

    /// The tool picker only shows for the first responder, so claim it once on screen.
    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { becomeFirstResponder() }
    }

    func updateContentSize() {
        guard bounds.width > 0 else { return }
        let inkBottom = drawing.strokes.isEmpty ? 0 : drawing.bounds.maxY
        let height = max(minimumHeight, bounds.height, inkBottom + 800)
        let size = CGSize(width: bounds.width, height: height)
        if contentSize != size { contentSize = size }
    }
}
