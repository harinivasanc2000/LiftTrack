import SwiftUI
import Combine

struct SettingsView: View {
    @EnvironmentObject var dataStore: DataStore
    @Environment(\.dismiss) var dismiss
    @State private var showResetAlert = false

    var body: some View {
        NavigationStack {
            List {
                // Performance
                Section {
                    Toggle(isOn: $dataStore.performanceMode) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Performance mode")
                                Text("Reduces animations for older devices")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "bolt.fill").foregroundStyle(Color.lt_amber)
                        }
                    }
                    .onChange(of: dataStore.performanceMode) { _ in dataStore.savePerformanceMode() }

                    if isLowPowerMode {
                        HStack {
                            Image(systemName: "battery.25").foregroundStyle(.red)
                            Text("Low Power Mode active — performance mode enabled")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                } header: { Text("Performance") }
                
                
                

                // Training Section
                Section {
                    // 1. Bind directly to the published variable using $
                    Picker("Default Style", selection: $dataStore.defaultTrainingType) {
                        ForEach(TrainingType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    // 2. Listen for changes, and call the function to save it!
                    .onChange(of: dataStore.defaultTrainingType) { newValue in
                        dataStore.setDefaultTrainingType(newValue)
                    }
                } header: { Text("Training") }

                // Subscription
                Section {
                    Picker("Tier", selection: Binding(
                        get: { SubscriptionTier.current },
                        set: { SubscriptionTier.current = $0; dataStore.objectWillChange.send() }
                    )) {
                        Text("Free").tag(SubscriptionTier.free)
                        Text("Premium ✦").tag(SubscriptionTier.premium)
                    }
                    if SubscriptionTier.current == .free {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Premium includes:").font(.caption.bold())
                            Text("• Unlimited routines & folders")
                            Text("• ML workout recommendations")
                            Text("• CSV import from Strong / Heavy")
                        }
                        .font(.caption).foregroundStyle(.secondary)
                        .padding(.vertical, 2)
                    }
                } header: { Text("Subscription") }

                // Data
                Section {
                    Button(role: .destructive) { showResetAlert = true } label: {
                        Label("Reset all data", systemImage: "trash")
                    }
                } header: { Text("Data") }

                // About
                Section {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Build target")
                        Spacer()
                        Text("iOS 17 · iPhone 11+").foregroundStyle(.secondary)
                    }
                } header: { Text("About") }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } }
            }
            .alert("Reset All Data?", isPresented: $showResetAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Reset", role: .destructive) { dataStore.resetAllData(); dismiss() }
            } message: {
                Text("All workouts, plans, and trophies will be permanently deleted.")
            }
        }
    }
}
