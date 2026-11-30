import ServiceManagement
import SwiftUI

struct LoginSettings: View {
    @ViewState private var status: SMAppService.Status = .notRegistered
    @ViewState private var error: String?

    private var service: SMAppService { .mainApp }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Toggle("Beim Anmelden starten", isOn: Binding(
                get: { status == .enabled || status == .requiresApproval },
                set: changeLoginSetting
            ))
            .toggleStyle(.switch)
            .fontWeight(.medium)
            Text("Tastenwerk öffnet sich nach der Anmeldung in der Menüleiste.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if status == .requiresApproval {
                Text("Erlaube Tastenwerk in den macOS-Anmeldeobjekten.")
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Anmeldeobjekte öffnen") { SMAppService.openSystemSettingsLoginItems() }
            }
            if let error {
                Label(error, systemImage: "exclamationmark.circle")
                    .font(.callout)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(width: 340, alignment: .leading)
        .padding(22)
        .fixedSize(horizontal: true, vertical: true)
        .onAppear { status = service.status }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            status = service.status
            error = nil
        }
    }

    private func changeLoginSetting(_ enabled: Bool) {
        error = nil
        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            let current = service.status
            if enabled && current != .requiresApproval && current != .enabled {
                self.error = "macOS konnte Tastenwerk nicht zu den Anmeldeobjekten hinzufügen."
            } else if !enabled && current != .notRegistered && current != .notFound {
                self.error = "macOS konnte Tastenwerk nicht aus den Anmeldeobjekten entfernen."
            }
        }
        status = service.status
    }
}
