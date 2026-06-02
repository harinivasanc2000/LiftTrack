import SwiftUI

struct CSVImportSheet: View {
    @EnvironmentObject var dataStore: DataStore
    @Environment(\.dismiss) private var dismiss

    @State private var csvText = ""
    @State private var statusMessage = ""
    @State private var isError = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("Paste export from Strong, Heavy, or similar apps.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                TextEditor(text: $csvText)
                    .font(.system(.caption, design: .monospaced))
                    .frame(minHeight: 200)
                    .padding(8)
                    .background(Color.primary.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: LT.r2))

                if !statusMessage.isEmpty {
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundStyle(isError ? Color.lt_red : Color.lt_green)
                }

                Spacer()
            }
            .padding(LT.pad)
            .navigationTitle("Import CSV")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import") { runImport() }
                        .disabled(csvText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func runImport() {
        let result = CSVImportService.parse(csvText)
        if result.sessions.isEmpty {
            isError = true
            statusMessage = result.errors.first ?? "No sessions imported."
            return
        }
        for session in result.sessions { dataStore.addSession(session) }
        isError = false
        statusMessage = "Imported \(result.sessions.count) workout\(result.sessions.count == 1 ? "" : "s")."
        if !result.errors.isEmpty {
            statusMessage += " \(result.errors.joined(separator: " "))"
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { dismiss() }
    }
}
