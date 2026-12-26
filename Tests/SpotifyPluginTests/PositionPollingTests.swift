import AppKit
@testable import SpotifyPlugin
import StatusBarKit
import Synchronization
import Testing

/// While the popup is closed, nothing may keep asking Spotify for the player position:
/// every question starts an `osascript` process.
@MainActor
@Suite(.serialized)
struct PositionPollingTests {
    private let scripts = ScriptLog()

    private func makeService() -> SpotifyService {
        SpotifyService(pollInterval: 0.02) { [scripts] in scripts.record($0) }
    }

    /// Position requests made during the next 0.3 seconds, about 15 poll intervals.
    private func positionRequestsFromNow() async throws -> Int {
        // Let a request that was already on its way finish first.
        try await Task.sleep(for: .milliseconds(100))
        let before = scripts.positionRequests
        try await Task.sleep(for: .milliseconds(300))
        return scripts.positionRequests - before
    }

    @Test
    func `polling asks for the position until it is stopped`() async throws {
        let service = makeService()
        service.startPositionPolling()
        #expect(try await positionRequestsFromNow() > 0)

        service.stopPositionPolling()
        #expect(try await positionRequestsFromNow() == 0)
    }

    @Test
    func `starting twice leaves no timer behind after one stop`() async throws {
        let service = makeService()
        service.startPositionPolling()
        service.startPositionPolling()
        service.stopPositionPolling()
        #expect(try await positionRequestsFromNow() == 0)
    }

    /// A click on the widget while the popup is open closes it on mouse down (the click monitor of
    /// `PopupPanel`), then toggles it on mouse up. The panel refuses to reopen that soon.
    @Test(.enabled(if: NSScreen.main != nil, "needs a display"))
    func `closing the popup with a click on the widget stops polling`() async throws {
        _ = NSApplication.shared
        Theme.configure(provider: TestTheme())
        let widget = SpotifyWidget(service: makeService())
        defer { widget.stop() }

        widget.togglePopup()
        let panel = try #require(widget.popupPanel)
        #expect(panel.isVisible)

        panel.hidePopup()
        widget.togglePopup()
        #expect(!panel.isVisible)
        #expect(try await positionRequestsFromNow() == 0)
    }
}

private final class ScriptLog: Sendable {
    private let scripts = Mutex<[String]>([])

    var positionRequests: Int {
        scripts.withLock { $0.count { $0.hasSuffix("get player position") } }
    }

    func record(_ script: String) -> String {
        scripts.withLock { $0.append(script) }
        return script.hasSuffix("get player position") ? "1.0" : "NOT_PLAYING"
    }
}
