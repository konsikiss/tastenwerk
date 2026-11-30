import AppKit

struct ActionFeedback: Equatable {
    var text: String
    var isError = false
    var settings: SettingsPane?

    enum SettingsPane: String {
        case automation = "Privacy_Automation"
        case accessibility = "Privacy_Accessibility"

        func open() {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(rawValue)") {
                NSWorkspace.shared.open(url)
            }
        }
    }
}

@MainActor
enum Actions {
    static let spotifyID = "com.spotify.client"

    static func perform(_ mapping: Mapping) -> ActionFeedback {
        switch mapping.action {
        case .spotifyUp: changeSpotifyVolume(by: mapping.step)
        case .spotifyDown: changeSpotifyVolume(by: -mapping.step)
        case .sendShortcut: send(mapping.destination)
        }
    }

    private static func changeSpotifyVolume(by delta: Int) -> ActionFeedback {
        guard NSWorkspace.shared.urlForApplication(withBundleIdentifier: spotifyID) != nil else {
            return .init(text: L10n.text("The Spotify desktop app was not found."), isError: true)
        }
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: spotifyID).isEmpty else {
            return .init(text: L10n.text("Open Spotify to adjust the volume."), isError: true)
        }

        let script = NSAppleScript(source: """
        with timeout of 3 seconds
            tell application id "\(spotifyID)"
                set newVolume to (sound volume) + (\(delta))
                if newVolume < 0 then set newVolume to 0
                if newVolume > 100 then set newVolume to 100
                set sound volume to newVolume
                return sound volume
            end tell
        end timeout
        """)
        var error: NSDictionary?
        let response = script?.executeAndReturnError(&error)
        if let code = error?[NSAppleScript.errorNumber] as? Int {
            switch code {
            case -1743:
                return .init(text: L10n.text("Allow Tastenwerk to control Spotify in Automation settings."),
                    isError: true, settings: .automation)
            case -600, -609:
                return .init(text: L10n.text("Open Spotify to adjust the volume."), isError: true)
            default:
                return .init(text: L10n.format("Spotify could not change the volume (%lld).", code), isError: true)
            }
        }
        guard let response, error == nil else {
            return .init(text: L10n.text("Spotify could not change the volume."), isError: true)
        }
        return .init(text: L10n.format("Spotify volume: %lld%%", Int(response.int32Value)))
    }

    private static func send(_ shortcut: Shortcut?) -> ActionFeedback {
        guard let shortcut, let target = NSWorkspace.shared.frontmostApplication else {
            return .init(text: L10n.text("There is no active app to receive the shortcut."), isError: true)
        }
        guard CGPreflightPostEventAccess() || CGRequestPostEventAccess() else {
            return .init(text: L10n.text("Allow Tastenwerk to send keystrokes in Accessibility settings."),
                isError: true, settings: .accessibility)
        }
        guard let source = CGEventSource(stateID: .privateState),
              let down = CGEvent(keyboardEventSource: source, virtualKey: shortcut.keyCode, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: shortcut.keyCode, keyDown: false) else {
            return .init(text: L10n.text("The shortcut could not be sent."), isError: true)
        }
        down.flags = CGEventFlags(rawValue: UInt64(shortcut.modifiers))
        up.flags = down.flags
        // Target the foreground app directly so the generated events cannot retrigger global hotkeys.
        down.postToPid(target.processIdentifier)
        up.postToPid(target.processIdentifier)
        return .init(text: L10n.format("Shortcut sent to %@", target.localizedName ?? L10n.text("the active app")))
    }
}
