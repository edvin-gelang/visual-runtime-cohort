import AppKit
import SwiftUI

public struct ContentView: View {
    let session: VisualRuntimeSession

    public init(session: VisualRuntimeSession) {
        self.session = session
    }

    public var body: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                WindowDragView()
                    .frame(height: 28)

                MetalView(session: session)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("q to close, r to reload · scroll to pan · pinch to zoom")
                Text("backend: \(session.backendName)")
            }
            .font(.body.monospaced().weight(.medium))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.8), radius: 2, x: 0, y: 1)
            .padding(12)
            .padding(.top, 28)
            .allowsHitTesting(false)
        }
        .frame(minWidth: 800, minHeight: 600)
    }
}

private struct WindowDragView: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        WindowDraggingNSView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

private final class WindowDraggingNSView: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
    }

    required init?(coder: NSCoder) { fatalError() }

    override var mouseDownCanMoveWindow: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        window?.performDrag(with: event)
    }
}
