import SwiftUI

struct MappingEditor: View {
    private enum CaptureField { case trigger, destination }

    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: MappingStore
    private let existing: Mapping?

    @ViewState private var trigger: Shortcut?
    @ViewState private var destination: Shortcut?
    @ViewState private var action: ActionKind
    @ViewState private var step: Int
    @ViewState private var field: CaptureField?
    @ViewState private var eventMonitor: Any?
    @ViewState private var error: String?

    init(store: MappingStore, existing: Mapping?) {
        self.store = store
        self.existing = existing
        _trigger = ViewState(initialValue: existing?.trigger)
        _destination = ViewState(initialValue: existing?.destination)
        _action = ViewState(initialValue: existing?.action ?? .spotifyUp)
        _step = ViewState(initialValue: existing?.step ?? 5)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(existing == nil ? "Neue Belegung" : "Belegung bearbeiten")
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: 14) {
                recorder("Auslöser", shortcut: trigger, field: .trigger)

                HStack(spacing: 12) {
                    fieldLabel("Aktion")
                    Picker("Aktion", selection: $action) {
                        ForEach(ActionKind.allCases) { kind in
                            Label(kind.title, systemImage: kind.icon).tag(kind)
                        }
                    }
                    .labelsHidden()
                    .onChange(of: action) { _ in
                        stopRecording()
                        error = nil
                    }
                }

                if action.isSpotify {
                    HStack(spacing: 12) {
                        fieldLabel("Schrittweite")
                        Text("\(step) Prozentpunkte")
                            .monospacedDigit()
                            .frame(width: 108, alignment: .leading)
                        Stepper("Schrittweite", value: $step, in: 1...100)
                            .accessibilityValue("\(step) Prozentpunkte")
                            .labelsHidden()
                        Spacer()
                    }
                } else {
                    recorder("Zu sendendes Kürzel", shortcut: destination, field: .destination)
                }
            }

            if let error {
                Label(error, systemImage: "exclamationmark.circle")
                    .font(.callout)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let field {
                Text(field == .trigger
                    ? "Drücke ein Kürzel mit ⌃, ⌥ oder ⌘ oder eine Funktionstaste. Esc bricht ab."
                    : "Drücke die Taste oder Kombination, die an die aktive App gesendet wird.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            HStack(spacing: 10) {
                Spacer()
                Button("Abbrechen") {
                    stopRecording()
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                Button("Speichern", action: save)
                    .keyboardShortcut(.defaultAction)
                    .disabled(trigger == nil || (!action.isSpotify && destination == nil) || field != nil)
            }
        }
        .padding(24)
        .frame(width: 500)
        .onDisappear { stopRecording() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
            stopRecording()
        }
    }

    private func fieldLabel(_ title: String) -> some View {
        Text(title)
            .fontWeight(.medium)
            .frame(width: 131, alignment: .leading)
            .accessibilityHidden(true)
    }

    private func recorder(_ title: String, shortcut: Shortcut?, field mode: CaptureField) -> some View {
        HStack(spacing: 12) {
            fieldLabel(title)
            Button {
                if field == mode { stopRecording() } else { startRecording(mode) }
            } label: {
                HStack(spacing: 9) {
                    if field == mode {
                        Image(systemName: "record.circle").foregroundStyle(.red)
                        Text("Tasten drücken …")
                    } else if let shortcut {
                        KeyCaps(shortcut: shortcut)
                    } else {
                        Image(systemName: "record.circle")
                        Text("Aufnehmen")
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, minHeight: 27, alignment: .leading)
                .padding(.horizontal, 5)
                .contentShape(Rectangle())
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("\(title) aufnehmen")
            .accessibilityValue(field == mode ? "Aufnahme läuft" : shortcut?.spokenName ?? "Kein Kürzel aufgenommen")
            .help(field == mode ? "Aufnahme abbrechen" : "Tasten direkt aufnehmen")
        }
    }

    private func startRecording(_ mode: CaptureField) {
        stopRecording()
        error = nil
        field = mode
        store.setRecording(true)
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handleCapture(event, mode: mode)
        }
        if eventMonitor == nil {
            stopRecording()
            error = "Die Tastenaufnahme konnte nicht gestartet werden."
        }
    }

    private func handleCapture(_ event: NSEvent, mode: CaptureField) -> NSEvent? {
        guard !event.isARepeat else { return nil }
        let shortcut = Shortcut(keyCode: event.keyCode, flags: event.modifierFlags)
        if mode == .trigger && shortcut.keyCode == 53 && shortcut.flags.isEmpty {
            stopRecording()
            error = nil
            return nil
        }
        if mode == .trigger && !shortcut.isGlobalTrigger {
            error = "Wähle eine Funktionstaste oder ergänze ⌃, ⌥ oder ⌘."
            return nil
        }
        if mode == .trigger { trigger = shortcut } else { destination = shortcut }
        error = nil
        stopRecording()
        return nil
    }

    private func stopRecording() {
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
            self.eventMonitor = nil
        }
        if field != nil {
            field = nil
            store.setRecording(false)
        }
    }

    private func save() {
        guard let trigger else { return }
        let next = Mapping(id: existing?.id ?? UUID(), trigger: trigger, action: action,
            step: step, destination: action.isSpotify ? nil : destination, enabled: existing?.enabled ?? true)
        if let problem = store.save(next) {
            error = problem
        } else {
            dismiss()
        }
    }
}
