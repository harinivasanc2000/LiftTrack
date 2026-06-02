import SwiftUI
import Combine

struct SettingsView: View {
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var content: RemoteContentService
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
                    .onChange(of: dataStore.performanceMode) { _, _ in dataStore.savePerformanceMode() }

                    if isLowPowerMode {
                        HStack {
                            Image(systemName: "battery.25").foregroundStyle(.red)
                            Text("Low Power Mode active — performance mode enabled")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Toggle(isOn: $dataStore.compactUI) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Compact layout")
                                Text("Tighter spacing for smaller screens")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "rectangle.compress.vertical")
                                .foregroundStyle(Color.accent)
                        }
                    }
                    .onChange(of: dataStore.compactUI) { _, _ in dataStore.saveCompactUI() }

                    Toggle(isOn: $dataStore.restSoundsEnabled) {
                        Label("Rest timer sound", systemImage: "speaker.wave.2")
                    }
                    .onChange(of: dataStore.restSoundsEnabled) { _, _ in dataStore.saveRestSounds() }

                    if LTDevice.isA13ClassPhone {
                        Text("Optimized defaults enabled for iPhone 11 / XR.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                } header: { Text("Performance") }

                Section {
                    Picker("Appearance", selection: $dataStore.appearance) {
                        ForEach(AppAppearance.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .onChange(of: dataStore.appearance) { _, _ in dataStore.saveAppearance() }

                    Picker("Weight unit", selection: $dataStore.weightUnit) {
                        ForEach(WeightUnit.allCases) { unit in
                            Text(unit.rawValue).tag(unit)
                        }
                    }
                    .onChange(of: dataStore.weightUnit) { _, _ in dataStore.saveWeightUnit() }
                } header: { Text("Display") }

                // Training Section
                Section {
                    // 1. Bind directly to the published variable using $
                    Picker("Default Style", selection: $dataStore.defaultTrainingType) {
                        ForEach(TrainingType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    // 2. Listen for changes, and call the function to save it!
                    .onChange(of: dataStore.defaultTrainingType) { _, newValue in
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
                            Text("• ML coach insights on Home")
                        }
                        .font(.caption).foregroundStyle(.secondary)
                        .padding(.vertical, 2)
                    }
                } header: { Text("Subscription") }

                Section {
                    NavigationLink(destination: PlateCalculatorSheet().environmentObject(dataStore)) {
                        Label("Plate calculator & bar weight", systemImage: "scalemass")
                    }
                    if SubscriptionTier.current == .premium {
                        Text("Premium: ML rest suggestions, CSV import, unlimited plans.")
                            .font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text("Upgrade to Premium for ML suggestions, CSV import, and unlimited plans.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                } header: { Text("Customization") }

                // Remote content
                Section {
                    HStack {
                        Text("Quotes & tips")
                        Spacer()
                        Text(content.quotes.isEmpty ? "Local" : "\(content.quotes.count) quotes loaded")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Button("Refresh content") {
                        Task { await content.fetchLatestContent() }
                    }
                    .foregroundStyle(Color.accent)
                } header: { Text("Cloud content") }

                // Data
                Section {
                    Button(role: .destructive) { showResetAlert = true } label: {
                        Label("Reset all data", systemImage: "trash")
                    }
                } header: { Text("Data") }

                // Body
                Section {
                    NavigationLink(destination: BodyweightView()) {
                        Label("Body Stats & Weight", systemImage: "figure.stand")
                    }
                } header: { Text("Tracking") }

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
