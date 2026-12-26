import AppKit
@testable import SpotifyPlugin
import SwiftUI
import Testing

struct WaveformMotionTests {
    @Test
    func `heights stay within the limits`() {
        let start = Date(timeIntervalSinceReferenceDate: 820_000_000)
        for frame in 0..<1_800 {
            let date = start.addingTimeInterval(Double(frame) / 30)
            for bar in 0..<WaveformMotion.barCount {
                let height = WaveformMotion.height(ofBar: bar, at: date)
                #expect((WaveformMotion.minHeight...WaveformMotion.maxHeight).contains(height))
            }
        }
    }
}

/// The timer may run only while a waveform is playing in a window: it is the only thing that costs
/// CPU during playback.
@MainActor
@Suite(.serialized)
struct WaveformClockTests {
    private let view = WaveformBarsView(frame: NSRect(x: 0, y: 0, width: 18, height: 14))
    private let window: NSWindow = {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 40, height: 40), styleMask: .borderless, backing: .buffered, defer: true
        )
        window.isReleasedWhenClosed = false
        return window
    }()

    @Test
    func `the timer runs only while playing`() {
        window.contentView?.addSubview(view)
        #expect(!WaveformClock.shared.isRunning)

        view.isPlaying = true
        #expect(WaveformClock.shared.isRunning)

        view.isPlaying = false
        #expect(!WaveformClock.shared.isRunning)
    }

    @Test
    func `the timer runs only while the view is in a window`() {
        view.isPlaying = true
        #expect(!WaveformClock.shared.isRunning)

        window.contentView?.addSubview(view)
        #expect(WaveformClock.shared.isRunning)

        view.removeFromSuperview()
        #expect(!WaveformClock.shared.isRunning)
    }

    @Test
    func `the timer keeps running until the last display stops`() {
        let second = WaveformBarsView(frame: view.frame)
        window.contentView?.addSubview(view)
        window.contentView?.addSubview(second)
        view.isPlaying = true
        second.isPlaying = true

        view.isPlaying = false
        #expect(WaveformClock.shared.isRunning)

        second.isPlaying = false
        #expect(!WaveformClock.shared.isRunning)
    }

    @Test
    func `the timer stops when a view goes away while playing`() {
        autoreleasepool {
            let lost = WaveformBarsView(frame: view.frame)
            window.contentView?.addSubview(lost)
            lost.isPlaying = true
            #expect(WaveformClock.shared.isRunning)
            lost.removeFromSuperview()
        }
        WaveformClock.shared.tick()
        #expect(!WaveformClock.shared.isRunning)
    }
}
