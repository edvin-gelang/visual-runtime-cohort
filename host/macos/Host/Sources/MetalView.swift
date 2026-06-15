import AppKit
import QuartzCore
import SwiftUI

// MARK: - Backing NSView

final class MetalNSView: NSView {

    weak var interactionHandler: MetalView.Coordinator?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError() }

    // AppKit calls this once when wantsLayer = true to create the backing layer.
    override func makeBackingLayer() -> CALayer {
        CAMetalLayer()
    }

    override var wantsUpdateLayer: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    var drawableSizeDidChange: ((CGSize) -> Void)?

    var metalLayer: CAMetalLayer { layer as! CAMetalLayer }

    override func scrollWheel(with event: NSEvent) {
        interactionHandler?.handleScrollWheel(event)
    }

    override func magnify(with event: NSEvent) {
        interactionHandler?.handleMagnify(event)
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        updateDrawableSize(newSize)
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        updateDrawableSize(frame.size)
    }

    func updateDrawableSize(_ size: NSSize) {
        let scale = window?.backingScaleFactor ?? 1.0
        metalLayer.contentsScale = scale
        let drawableSize = CGSize(width: size.width * scale, height: size.height * scale)
        metalLayer.drawableSize = drawableSize
        drawableSizeDidChange?(drawableSize)
    }
}

// MARK: - SwiftUI wrapper

struct MetalView: NSViewRepresentable {
    let session: VisualRuntimeSession

    func makeCoordinator() -> Coordinator { Coordinator(session: session) }

    func makeNSView(context: Context) -> MetalNSView {
        let view = MetalNSView()
        context.coordinator.start(view: view)
        return view
    }

    func updateNSView(_ view: MetalNSView, context: Context) {}

    // MARK: Coordinator - owns the display link and drives visual runtime ticks

    final class Coordinator: NSObject {
        let session: VisualRuntimeSession
        private weak var metalView: MetalNSView?
        private var displayLink: CADisplayLink?
        private var scrollMonitor: Any?
        private var magnifyMonitor: Any?
        private var keyMonitor: Any?
        private var lastTime: Double = 0

        init(session: VisualRuntimeSession) { self.session = session }

        func start(view: MetalNSView) {
            metalView = view
            view.interactionHandler = self
            view.drawableSizeDidChange = { [weak session] size in
                session?.resize(width: UInt32(size.width), height: UInt32(size.height))
            }
            view.updateDrawableSize(view.frame.size)
            session.attach(view.metalLayer)

            let displayLink = view.displayLink(target: self, selector: #selector(displayLinkFired(_:)))
            displayLink.add(to: .main, forMode: .common)
            self.displayLink = displayLink

            scrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                guard let self, self.shouldHandle(event) else { return event }
                self.handleScrollWheel(event)
                return event
            }
            magnifyMonitor = NSEvent.addLocalMonitorForEvents(matching: .magnify) { [weak self] event in
                guard let self, self.shouldHandle(event) else { return event }
                self.handleMagnify(event)
                return event
            }
            keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self, event.window == self.metalView?.window else { return event }
                switch event.charactersIgnoringModifiers {
                case "q":
                    NSApp.terminate(nil)
                    return nil
                case "r":
                    self.session.reload()
                    return nil
                default:
                    return event
                }
            }
        }

        private func shouldHandle(_ event: NSEvent) -> Bool {
            guard let view = metalView, let window = view.window, event.window == window else {
                return false
            }
            let loc = view.convert(event.locationInWindow, from: nil)
            return view.bounds.contains(loc)
        }

        func handleScrollWheel(_ event: NSEvent) {
            var dx = event.scrollingDeltaX
            var dy = -event.scrollingDeltaY
            if event.isDirectionInvertedFromDevice {
                dy = -dy
            }

            let lineScale: Float = event.hasPreciseScrollingDeltas ? 1.0 : 16.0
            let pixelScale = Float(metalView?.window?.backingScaleFactor ?? 1.0)
            session.pan(
                x: Float(dx) * lineScale * pixelScale,
                y: Float(dy) * lineScale * pixelScale
            )
        }

        func handleMagnify(_ event: NSEvent) {
            let pivot = locationInDrawablePixels(event)
            session.zoom(
                factor: Float(event.magnification),
                pivotX: pivot.x,
                pivotY: pivot.y
            )
        }

        // AppKit view coordinates are bottom-left origin; convert to drawable
        // pixels with top-left origin (+y down) to match the runtime.
        private func locationInDrawablePixels(_ event: NSEvent) -> (x: Float, y: Float) {
            guard let view = metalView else { return (0, 0) }
            let loc = view.convert(event.locationInWindow, from: nil)
            let scale = Float(view.window?.backingScaleFactor ?? 1.0)
            let pixelX = Float(loc.x) * scale
            let pixelY = Float(view.bounds.height - loc.y) * scale
            return (pixelX, pixelY)
        }

        @objc private func displayLinkFired(_ displayLink: CADisplayLink) {
            let now = displayLink.timestamp
            let dt  = lastTime == 0 ? 0.0 : Float(now - lastTime)
            lastTime = now
            session.tick(dt)
        }

        deinit {
            displayLink?.invalidate()
            if let scrollMonitor { NSEvent.removeMonitor(scrollMonitor) }
            if let magnifyMonitor { NSEvent.removeMonitor(magnifyMonitor) }
            if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        }
    }
}
