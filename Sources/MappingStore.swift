import AppKit
import Carbon
import Combine

@MainActor
final class MappingStore: ObservableObject {
    @Published private(set) var mappings: [Mapping]
    @Published private(set) var unavailable: Set<UUID> = []
    @Published private(set) var feedback: ActionFeedback?

    private let defaults: UserDefaults
    private let hotKeys = HotKeys()
    private let storageKey = "shortcutMappings.v1"
    private var recording = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.mappings = []
        if let data = defaults.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode([Mapping].self, from: data) {
            mappings = saved
        }
        hotKeys.onPress = { [weak self] id in
            guard let self, !self.recording,
                  let mapping = self.mappings.first(where: { $0.id == id && $0.enabled }) else { return }
            self.perform(mapping)
        }
        restoreRegistrations()
    }

    var activeCount: Int { mappings.filter { $0.enabled && !unavailable.contains($0.id) }.count }

    func save(_ mapping: Mapping) -> String? {
        guard mapping.trigger.isGlobalTrigger else {
            return L10n.text("Use a function key or include ⌃, ⌥ or ⌘.")
        }
        guard !mappings.contains(where: { $0.id != mapping.id && $0.trigger == mapping.trigger }) else {
            return L10n.text("This shortcut already has an assignment in Tastenwerk.")
        }
        guard mapping.action.isSpotify || mapping.destination != nil else {
            return L10n.text("Record the shortcut to send.")
        }
        if mapping.enabled {
            guard hotKeys.register(mapping.trigger, for: mapping.id) else {
                return L10n.text("macOS could not register this shortcut. Choose a different shortcut.")
            }
        } else {
            hotKeys.unregister(mapping.id)
        }
        if let index = mappings.firstIndex(where: { $0.id == mapping.id }) {
            mappings[index] = mapping
        } else {
            mappings.append(mapping)
        }
        unavailable.remove(mapping.id)
        persist()
        return nil
    }

    func setEnabled(_ enabled: Bool, for mapping: Mapping) {
        guard var current = mappings.first(where: { $0.id == mapping.id }) else { return }
        current.enabled = enabled
        if let error = save(current) { feedback = .init(text: error, isError: true) }
    }

    func remove(_ id: UUID) {
        hotKeys.unregister(id)
        mappings.removeAll { $0.id == id }
        unavailable.remove(id)
        persist()
    }

    func setRecording(_ value: Bool) {
        guard value != recording else { return }
        recording = value
        if value {
            hotKeys.unregisterAll()
        } else {
            restoreRegistrations()
        }
    }

    func addSpotifyExample() {
        let flags: NSEvent.ModifierFlags = [.control, .option, .command]
        let suggestions: [(ActionKind, Int)] = [(.spotifyUp, kVK_UpArrow), (.spotifyDown, kVK_DownArrow)]
        for (action, keyCode) in suggestions {
            let mapping = Mapping(trigger: Shortcut(keyCode: UInt16(keyCode), flags: flags), action: action)
            if let error = save(mapping) {
                feedback = .init(text: "\(action.title) · \(error)", isError: true)
            }
        }
    }

    func perform(_ mapping: Mapping) {
        feedback = Actions.perform(mapping)
    }

    private func restoreRegistrations() {
        unavailable = Set(mappings.filter {
            $0.enabled && !hotKeys.register($0.trigger, for: $0.id)
        }.map(\.id))
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(mappings) { defaults.set(data, forKey: storageKey) }
    }
}
