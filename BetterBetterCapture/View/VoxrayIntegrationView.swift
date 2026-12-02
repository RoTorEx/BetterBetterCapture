import SwiftUI

struct VoxrayIntegrationView: View {
    @Bindable var calls: CallWorkflow
    let isStopping: Bool
    private var processingDisabled: Bool { isStopping || calls.profile.isEmpty }
    private var callNameUnavailableReason: String? {
        if isStopping { return "Call name is locked while the recording finishes saving." }
        if calls.profile.isEmpty { return "Select a destination to name the call." }
        return nil
    }

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 8) {
                Picker("Destination", selection: $calls.profile) {
                    Text("Unassigned — save locally").tag("")
                    ForEach(calls.profiles) { Text($0.id).tag($0.id) }
                }
                .disabled(isStopping)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Call name (optional)")
                        .foregroundStyle(processingDisabled ? .secondary : .primary)
                    TextField("Call name", text: $calls.name,
                              prompt: Text(processingDisabled ? "Unavailable" : "Enter call name"))
                        .textFieldStyle(.roundedBorder)
                        .disabled(processingDisabled)
                        .opacity(processingDisabled ? 0.5 : 1)
                        .accessibilityHint(callNameUnavailableReason ?? "Editable before and during recording.")
                    if let reason = callNameUnavailableReason {
                        Text(reason).font(.caption).foregroundStyle(.secondary)
                    }
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 16) { processingOptions }
                    VStack(alignment: .leading, spacing: 8) { processingOptions }
                }
                if calls.profile.isEmpty {
                    Text("Saved locally. No Voxray processing.")
                        .font(.caption).foregroundStyle(.secondary)
                } else if let destination = calls.profiles.first(where: { $0.id == calls.profile }) {
                    Text("The recording and any transcript go in a call folder under \(destination.callsDir).")
                        .font(.caption).foregroundStyle(.secondary)
                    if calls.deleteOriginal {
                        Text("After verifying the profile copy, the recorder deletes its original and recovery media.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                if calls.integrationError != nil {
                    Text(calls.integrationError ?? "Voxray unavailable. Recording still works.")
                        .font(.caption).foregroundStyle(.secondary)
                    Button("Retry Voxray") { Task { await calls.refresh() } }
                }
            }
        } label: {
            Text("Voxray (\(calls.version ?? "version unavailable"))")
                .font(.headline)
        }
        .padding(16)
        .task { await calls.refresh() }
    }

    @ViewBuilder private var processingOptions: some View {
        Toggle("Transcript", isOn: $calls.transcribe)
            .toggleStyle(.checkbox).disabled(processingDisabled)
            .fixedSize(horizontal: true, vertical: false)
        Toggle("Delete original recording", isOn: $calls.deleteOriginal)
            .toggleStyle(.checkbox).disabled(processingDisabled)
            .fixedSize(horizontal: true, vertical: false)
    }
}
