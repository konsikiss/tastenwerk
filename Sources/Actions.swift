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
            return .init(text: "Die Spotify-Desktop-App wurde nicht gefunden.", isError: true)
        }
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: spotifyID).isEmpty else {
            return .init(text: "Öffne Spotify, um die Lautstärke zu ändern.", isError: true)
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
                return .init(text: "Erlaube Tastenwerk unter „Automation“, Spotify zu steuern.",
                    isError: true, settings: .automation)
            case -600, -609:
                return .init(text: "Öffne Spotify, um die Lautstärke zu ändern.", isError: true)
            default:
                return .init(text: "Spotify konnte die Lautstärke nicht ändern (\(code)).", isError: true)
            }
        }
        guard let response, error == nil else {
            return .init(text: "Spotify konnte die Lautstärke nicht ändern.", isError: true)
        }
        return .init(text: "Spotify-Lautstärke \(response.int32Value) %")
    }

    private static func send(_ shortcut: Shortcut?) -> ActionFeedback {
        guard let shortcut, let target = NSWorkspace.shared.frontmostApplication else {
            return .init(text: "Gerade ist kein Fenster für das Tastenkürzel aktiv.", isError: true)
        }
        guard CGPreflightPostEventAccess() || CGRequestPostEventAccess() else {
            return .init(text: "Erlaube Tastenwerk unter „Bedienungshilfen“, Tasten zu senden.",
                isError: true, settings: .accessibility)
        }
        guard let source = CGEventSource(stateID: .privateState),
              let down = CGEvent(keyboardEventSource: source, virtualKey: shortcut.keyCode, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: shortcut.keyCode, keyDown: false) else {
            return .init(text: "Das Tastenkürzel konnte nicht gesendet werden.", isError: true)
        }
        down.flags = CGEventFlags(rawValue: UInt64(shortcut.modifiers))
        up.flags = down.flags
        // Target the foreground app directly so the generated events cannot retrigger global hotkeys.
        down.postToPid(target.processIdentifier)
        up.postToPid(target.processIdentifier)
        return .init(text: "Tastenkürzel gesendet an \(target.localizedName ?? "das aktive Programm")")
    }
}
