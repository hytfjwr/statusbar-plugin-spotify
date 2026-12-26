import AppKit
import SwiftUI

/// Animated waveform, drawn with layers that a timer resizes.
///
/// The load follows how often the bar is redrawn. Measured on two displays:
/// - A `TimelineView` at 30 fps lays out the whole bar again on every frame, in the app.
/// - A repeating `CAKeyframeAnimation` costs the app nothing, but adds more load to the window server
///   than the `TimelineView` added to both. `preferredFrameRateRange` did not bring it down enough.
struct WaveformView: NSViewRepresentable {
    let isPlaying: Bool

    func makeNSView(context: Context) -> WaveformBarsView {
        WaveformBarsView()
    }

    func updateNSView(_ view: WaveformBarsView, context: Context) {
        // What `.primary` shapes look like in the bar's glass, which layers do not get by themselves.
        view.barColor = context.environment.colorScheme == .dark
            ? CGColor(gray: 1, alpha: 0.18)
            : CGColor(gray: 0, alpha: 0.25)
        view.isPlaying = isPlaying
    }
}

// MARK: - WaveformBarsView

final class WaveformBarsView: NSView {
    private static let barWidth: CGFloat = 2
    private static let spacing: CGFloat = 2

    private let bars: [CALayer] = (0..<WaveformMotion.barCount).map { _ in CALayer() }

    /// The bars keep their last heights when this turns false: they stay visible while the widget
    /// fades the waveform out.
    var isPlaying = false {
        didSet { updateClock() }
    }

    var barColor: CGColor? {
        didSet {
            if barColor != oldValue {
                CATransaction.withoutActions {
                    bars.forEach { $0.backgroundColor = barColor }
                }
            }
        }
    }

    var barHeights: [CGFloat] {
        bars.map(\.bounds.height)
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        for bar in bars {
            bar.bounds.size = CGSize(width: Self.barWidth, height: WaveformMotion.minHeight)
            bar.cornerRadius = Self.barWidth / 2
            layer?.addSublayer(bar)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        let step = Self.barWidth + Self.spacing
        let firstX = bounds.midX - step * CGFloat(bars.count - 1) / 2
        CATransaction.withoutActions {
            for (index, bar) in bars.enumerated() {
                bar.position = CGPoint(x: firstX + step * CGFloat(index), y: bounds.midY)
            }
        }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateClock()
    }

    func setHeights(_ heights: [CGFloat]) {
        for (bar, height) in zip(bars, heights) {
            bar.bounds.size.height = height
        }
    }

    private func updateClock() {
        if isPlaying, window != nil {
            WaveformClock.shared.add(self)
        } else {
            WaveformClock.shared.remove(self)
        }
    }
}

// MARK: - WaveformClock

/// Moves the waveforms of all displays together, with one timer that runs only while one is playing.
@MainActor
final class WaveformClock {
    static let shared = WaveformClock()
    private static let framesPerSecond: Double = 15

    /// Weak: the host closes a display's bar window without telling the views in it.
    private let views = NSHashTable<WaveformBarsView>.weakObjects()
    private var timer: Timer?

    var isRunning: Bool {
        timer != nil
    }

    func add(_ view: WaveformBarsView) {
        guard !views.contains(view) else {
            return
        }
        views.add(view)
        if timer == nil {
            start()
        }
        tick()
    }

    func remove(_ view: WaveformBarsView) {
        views.remove(view)
        if views.allObjects.isEmpty {
            stop()
        }
    }

    private func start() {
        let timer = Timer(timeInterval: 1 / Self.framesPerSecond, repeats: true) { _ in
            MainActor.assumeIsolated {
                WaveformClock.shared.tick()
            }
        }
        timer.tolerance = timer.timeInterval * 0.2
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func stop() {
        timer?.invalidate()
        timer = nil
    }

    func tick() {
        let views = views.allObjects
        guard !views.isEmpty else {
            stop()
            return
        }
        let now = Date()
        let heights = (0..<WaveformMotion.barCount).map { WaveformMotion.height(ofBar: $0, at: now) }
        CATransaction.withoutActions {
            // A bar that is hidden, for example behind a full-screen window, does not need new heights.
            for view in views where view.window?.occlusionState.contains(.visible) == true {
                view.setHeights(heights)
            }
        }
    }
}

extension CATransaction {
    fileprivate static func withoutActions(_ changes: () -> Void) {
        begin()
        setDisableActions(true)
        changes()
        commit()
    }
}
