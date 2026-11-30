import AppKit
import Carbon

struct Shortcut: Codable, Equatable, Hashable {
    static let supportedModifiers: NSEvent.ModifierFlags = [.control, .option, .shift, .command]

    let keyCode: UInt16
    let modifiers: UInt

    init(keyCode: UInt16, flags: NSEvent.ModifierFlags) {
        self.keyCode = keyCode
        self.modifiers = flags.intersection(Self.supportedModifiers).rawValue
    }

    var flags: NSEvent.ModifierFlags { .init(rawValue: modifiers) }

    var isGlobalTrigger: Bool {
        Self.functionKeys[keyCode] != nil || !flags.intersection([.command, .option, .control]).isEmpty
    }

    var carbonModifiers: UInt32 {
        var value: UInt32 = 0
        if flags.contains(.control) { value |= UInt32(controlKey) }
        if flags.contains(.option) { value |= UInt32(optionKey) }
        if flags.contains(.shift) { value |= UInt32(shiftKey) }
        if flags.contains(.command) { value |= UInt32(cmdKey) }
        return value
    }

    var tokens: [String] {
        modifierNames.filter { flags.contains($0.0) }.map(\.1) + [keyName]
    }

    var spokenName: String {
        (modifierNames.filter { flags.contains($0.0) }.map(\.2) + [Self.spokenKeys[keyCode] ?? keyName])
            .joined(separator: " plus ")
    }

    private var modifierNames: [(NSEvent.ModifierFlags, String, String)] {
        [(.control, "⌃", "Control"), (.option, "⌥", "Wahltaste"),
         (.shift, "⇧", "Umschalttaste"), (.command, "⌘", "Befehlstaste")]
    }

    private var keyName: String {
        if let name = Self.specialKeys[keyCode] ?? Self.functionKeys[keyCode] { return name }
        if let input = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
           let rawLayout = TISGetInputSourceProperty(input, kTISPropertyUnicodeKeyLayoutData) {
            let data = Unmanaged<CFData>.fromOpaque(rawLayout).takeUnretainedValue()
            if let bytes = CFDataGetBytePtr(data) {
                let layout = UnsafeRawPointer(bytes).assumingMemoryBound(to: UCKeyboardLayout.self)
                var state: UInt32 = 0
                var length = 0
                var chars = [UniChar](repeating: 0, count: 8)
                let result = UCKeyTranslate(layout, keyCode, UInt16(kUCKeyActionDisplay), 0,
                    UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysMask),
                    &state, chars.count, &length, &chars)
                if result == noErr, length > 0 {
                    return String(utf16CodeUnits: chars, count: length).uppercased()
                }
            }
        }
        return "Taste \(keyCode)"
    }

    private static let specialKeys: [UInt16: String] = [
        36: "↩", 48: "⇥", 49: "Leertaste", 51: "⌫", 53: "Esc", 71: "Clear",
        76: "Enter", 114: "Help", 115: "↖", 116: "⇞", 117: "⌦", 119: "↘",
        121: "⇟", 123: "←", 124: "→", 125: "↓", 126: "↑",
        65: "Num ,", 67: "Num *", 69: "Num +", 75: "Num /", 78: "Num −", 81: "Num =",
        82: "Num 0", 83: "Num 1", 84: "Num 2", 85: "Num 3", 86: "Num 4", 87: "Num 5",
        88: "Num 6", 89: "Num 7", 91: "Num 8", 92: "Num 9"
    ]

    private static let spokenKeys: [UInt16: String] = [
        36: "Zeilenschaltung", 48: "Tabulator", 51: "Rücktaste", 53: "Escape", 115: "Pos1",
        116: "Bild auf", 117: "Entfernen", 119: "Ende", 121: "Bild ab",
        123: "Pfeil links", 124: "Pfeil rechts", 125: "Pfeil runter", 126: "Pfeil hoch"
    ]

    private static let functionKeys: [UInt16: String] = [
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7", 100: "F8",
        101: "F9", 109: "F10", 103: "F11", 111: "F12", 105: "F13", 107: "F14", 113: "F15",
        106: "F16", 64: "F17", 79: "F18", 80: "F19", 90: "F20"
    ]
}

enum ActionKind: String, Codable, CaseIterable, Identifiable {
    case spotifyUp, spotifyDown, sendShortcut

    var id: Self { self }

    var title: String {
        switch self {
        case .spotifyUp: "Spotify lauter"
        case .spotifyDown: "Spotify leiser"
        case .sendShortcut: "Tastenkürzel senden"
        }
    }

    var icon: String {
        switch self {
        case .spotifyUp: "speaker.wave.3"
        case .spotifyDown: "speaker.wave.1"
        case .sendShortcut: "arrow.turn.down.right"
        }
    }

    var isSpotify: Bool { self != .sendShortcut }
}

struct Mapping: Codable, Identifiable, Equatable {
    var id = UUID()
    var trigger: Shortcut
    var action: ActionKind
    var step = 5
    var destination: Shortcut?
    var enabled = true
}
