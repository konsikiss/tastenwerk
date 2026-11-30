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
            Text(existing == nil ? L10n.text("New Shortcut") : L10n.text("Edit Shortcut"))
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: 14) {
                recorder(L10n.text("Trigger"), shortcut: trigger, field: .trigger)

                HStack(spacing: 12) {
                    fieldLabel(L10n.text("Action"))
                    Picker("Action", selection: $action) {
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
                        fieldLabel(L10n.text("Volume Step"))
                        Text(L10n.volumeStep(step))
                            .monospacedDigit()
                            .frame(minWidth: 134, alignment: .leading)
                        Stepper("Volume Step", value: $step, in: 1...100)
                            .accessibilityValue(L10n.volumeStep(step))
                            .labelsHidden()
                        Spacer()
                    }
                } else {
                    recorder(L10n.text("Shortcut to Send"), shortcut: destination, field: .destination)
                }
            }

            if let error {
                Label(error, systemImage: "exclamationmark.circle")
                    .font(.callout)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let field {
                Text(field == .trigger
                    ? L10n.text("Press a function key or a shortcut with ⌃, ⌥ or ⌘. Press Esc to cancel.")
                    : L10n.text("Press the key or shortcut to send to the active app."))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            HStack(spacing: 10) {
                Spacer()
                Button("Cancel") {
                    stopRecording()
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                Button("Save", action: save)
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
                        Text("Press keys…")
                    } else if let shortcut {
                        KeyCaps(shortcut: shortcut)
                    } else {
                        Image(systemName: "record.circle")
                        Text("Record")
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, minHeight: 27, alignment: .leading)
                .padding(.horizontal, 5)
                .contentShape(Rectangle())
            }
            .buttonStyle(.bordered)
            .accessibilityLabel(L10n.format("Record %@", title))
            .accessibilityValue(field == mode ? L10n.text("Recording") : shortcut?.spokenName ?? L10n.text("No shortcut recorded"))
            .help(field == mode ? L10n.text("Cancel recording") : L10n.text("Record keys directly"))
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
            error = L10n.text("Shortcut recording could not start.")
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
            error = L10n.text("Use a function key or include ⌃, ⌥ or ⌘.")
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
