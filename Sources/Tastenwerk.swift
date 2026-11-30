import SwiftUI

// The generic type also works with the Command Line Tools SDK, which ships without SwiftUIMacros.
typealias ViewState<Value> = SwiftUI.State<Value>

@main
enum Tastenwerk {
    @MainActor
    static func main() {
        let application = NSApplication.shared
        let delegate = TastenwerkDelegate()
        application.delegate = delegate
        withExtendedLifetime(delegate) { application.run() }
    }
}

@MainActor
final class TastenwerkDelegate: NSObject, NSApplicationDelegate {
    private lazy var store = MappingStore()
    private var statusItem: NSStatusItem?
    private var editorWindow: NSWindow?
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        _ = store

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            let icon = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "Tastenwerk")
            icon?.isTemplate = true
            button.image = icon
            button.toolTip = "Tastenwerk"
            button.setAccessibilityLabel("Tastenwerk")
        }
        let menu = NSMenu()
        let edit = menu.addItem(withTitle: L10n.text("Open Shortcuts"), action: #selector(openEditor), keyEquivalent: "")
        edit.target = self
        let settings = menu.addItem(withTitle: L10n.text("Settings…"), action: #selector(openSettings), keyEquivalent: "")
        settings.target = self
        menu.addItem(.separator())
        let quit = menu.addItem(withTitle: L10n.text("Quit Tastenwerk"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        quit.target = NSApp
        item.menu = menu
        statusItem = item
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { openEditor() }
        return false
    }

    @objc private func openEditor() {
        if editorWindow == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: MainWindow(store: store)))
            window.title = "Tastenwerk"
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.isReleasedWhenClosed = false
            window.contentMinSize = NSSize(width: 650, height: 430)
            window.setContentSize(NSSize(width: 770, height: 500))
            window.center()
            editorWindow = window
        }
        editorWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func openSettings() {
        if settingsWindow == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: LoginSettings()))
            window.title = L10n.text("Tastenwerk Settings")
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

struct MainWindow: View {
    @ObservedObject var store: MappingStore
    @Environment(\.colorScheme) private var colorScheme
    @ViewState private var editor: EditorPresentation?

    private var accent: Color {
        colorScheme == .dark ? Color(red: 1, green: 0.66, blue: 0.51) : Color(red: 0.61, green: 0.23, blue: 0.13)
    }

    private var topSurface: Color {
        colorScheme == .dark ? Color(red: 0.16, green: 0.13, blue: 0.12) : Color(red: 0.99, green: 0.96, blue: 0.93)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if store.mappings.isEmpty {
                emptyState
            } else {
                mappingList
            }
            Divider()
            statusBar
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .tint(colorScheme == .dark ? Color(red: 0.61, green: 0.25, blue: 0.14) : accent)
        .sheet(item: $editor) { item in
            MappingEditor(store: store, existing: item.mapping)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            Image(systemName: "keyboard")
                .font(.system(size: 26, weight: .medium))
                .foregroundStyle(accent)
                .frame(width: 58, height: 58)
                .background(accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 15))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text("Keyboard Shortcuts").font(.system(size: 30, weight: .semibold, design: .default))
                    .tracking(-0.7)
                    .accessibilityAddTraits(.isHeader)
                Text("Your shortcuts for Spotify and other Mac apps.")
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 14)
            Button {
                editor = .init(mapping: nil)
            } label: {
                Label("New Shortcut", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut("n")
        }
        .padding(.horizontal, 25)
        .padding(.vertical, 20)
        .background(topSurface)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "command")
                .font(.system(size: 25, weight: .light))
                .foregroundStyle(accent)
                .accessibilityHidden(true)
                .padding(.bottom, 4)
            Text("No Shortcuts Yet")
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text("Record a shortcut or add two suggested shortcuts\nfor Spotify volume control.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("Add Spotify Examples") { store.addSpotifyExample() }
                .controlSize(.large)
                .padding(.top, 5)
        }
        .padding(25)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var mappingList: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Keyboard Shortcuts").frame(width: 200, alignment: .leading)
                Text("Action")
                Spacer()
                Text("Active").frame(width: 42)
                Color.clear.frame(width: 35, height: 1).accessibilityHidden(true)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 25)
            .padding(.vertical, 10)
            Divider()

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(store.mappings) { mapping in
                        row(mapping)
                        Divider().padding(.horizontal, 25)
                    }
                }
            }
        }
    }

    private func row(_ mapping: Mapping) -> some View {
        let unavailable = store.unavailable.contains(mapping.id)
        return HStack(spacing: 8) {
            Button { editor = .init(mapping: mapping) } label: {
                HStack(spacing: 8) {
                    KeyCaps(shortcut: mapping.trigger)
                        .frame(width: 200, alignment: .leading)
                    Image(systemName: mapping.action.icon)
                        .foregroundStyle(accent)
                        .frame(width: 23)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(mapping.action.title)
                            .fontWeight(.medium)
                        if unavailable {
                            Text("Shortcut currently unavailable")
                                .font(.caption)
                                .foregroundStyle(.red)
                        } else if mapping.action.isSpotify {
                            Text(L10n.volumeStep(mapping.step))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else if let destination = mapping.destination {
                            Text(destination.tokens.joined(separator: " "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .accessibilityLabel(destination.spokenName)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 13)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Edit Shortcut"))
            .help("Edit Shortcut")

            Toggle(L10n.format("%@ enabled", mapping.action.title), isOn: Binding(
                get: { mapping.enabled && !unavailable },
                set: { store.setEnabled($0, for: mapping) }
            ))
            .toggleStyle(.switch)
            .controlSize(.small)
            .labelsHidden()
            .frame(width: 42)

            Menu {
                Button("Edit") { editor = .init(mapping: mapping) }
                if mapping.action.isSpotify {
                    Button("Test Action") { store.perform(mapping) }
                }
                if unavailable {
                    Button("Disable") { store.setEnabled(false, for: mapping) }
                }
                Divider()
                Button("Delete", role: .destructive) { store.remove(mapping.id) }
            } label: {
                Image(systemName: "ellipsis.circle").font(.system(size: 16))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .frame(width: 35)
            .accessibilityLabel(L10n.format("Options for %@", mapping.action.title))
        }
        .padding(.horizontal, 25)
        .accessibilityElement(children: .contain)
    }

    private var statusBar: some View {
        HStack(spacing: 8) {
            Image(systemName: store.activeCount > 0 ? "circle.fill" : "circle")
                .font(.system(size: 7))
                .foregroundStyle(store.activeCount > 0 ? Color.green : Color.secondary)
                .accessibilityHidden(true)
            Text(store.activeCount == 1 ? L10n.text("1 active shortcut") : L10n.format("%lld active shortcuts", store.activeCount))
                .fixedSize()
            Spacer(minLength: 10)
            if let feedback = store.feedback {
                if feedback.isError {
                    Image(systemName: "exclamationmark.circle").foregroundStyle(.red)
                        .accessibilityHidden(true)
                }
                Text(feedback.text)
                    .multilineTextAlignment(.trailing)
                    .textSelection(.enabled)
                if let settings = feedback.settings {
                    Button("Open Settings") { settings.open() }
                        .controlSize(.small)
                }
            } else if store.activeCount > 0 {
                Text("Shortcuts work even when this window is closed.")
                    .multilineTextAlignment(.trailing)
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 25)
        .padding(.vertical, 10)
        .frame(minHeight: 40)
    }
}

private struct EditorPresentation: Identifiable {
    let id = UUID()
    let mapping: Mapping?
}

struct KeyCaps: View {
    let shortcut: Shortcut

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(shortcut.tokens.enumerated()), id: \.offset) { _, token in
                Text(token)
                    .font(.system(size: 13, weight: .medium))
                    .padding(.horizontal, 6)
                    .frame(minWidth: 24, minHeight: 24)
                    .background(.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(.primary.opacity(0.13)))
                    .fixedSize()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(shortcut.spokenName)
    }
}
