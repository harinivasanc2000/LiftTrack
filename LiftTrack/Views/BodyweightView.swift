import SwiftUI

struct BodyweightView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var entries: [BodyStatEntry] = []
    @State private var showAdd = false

    private let storageKey = "body_stats"
    private let encoder    = JSONEncoder()
    private let decoder    = JSONDecoder()

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    if entries.isEmpty {
                        LTEmptyState(icon: "figure.stand", title: "No body stats yet",
                                     subtitle: "Log your weight to track body composition over time.")
                            .padding(.top, 40)
                    } else {
                        // Chart
                        VStack(alignment: .leading, spacing: 10) {
                            LTSectionHeader(title: "Bodyweight — last \(min(entries.count, 12)) entries")
                            SimpleBarChart(
                                values: Array(entries.suffix(12).map(\.weightKg)),
                                labels: Array(entries.suffix(12).map { shortDate($0.date) })
                            )
                            .frame(height: 120)
                        }
                        .ltCard()

                        // Latest stats
                        if let latest = entries.last {
                            HStack(spacing: 10) {
                                LTStatChip(label: "Current", value: "\(String(format: "%.1f", latest.weightKg)) kg")
                                if entries.count >= 2 {
                                    let delta = latest.weightKg - entries[entries.count - 2].weightKg
                                    LTStatChip(label: "vs last",
                                               value: "\(delta >= 0 ? "+" : "")\(String(format: "%.1f", delta)) kg")
                                }
                                if let bf = latest.bodyFatPct {
                                    LTStatChip(label: "Body fat", value: "\(String(format: "%.1f", bf))%")
                                }
                            }
                        }

                        // History list
                        LTSectionHeader(title: "History")
                        ForEach(entries.reversed()) { entry in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(String(format: "%.1f", entry.weightKg)) kg")
                                        .font(.system(size: 16, weight: .semibold))
                                    Text(entry.date, style: .date)
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if let bf = entry.bodyFatPct {
                                    LTBadge(text: "\(String(format: "%.1f", bf))% fat", color: .secondary)
                                }
                            }
                            .ltCard(padding: 12)
                        }
                    }

                    Color.clear.frame(height: 8)
                }
                .padding(.horizontal, LT.pad)
                .padding(.top, 6).padding(.bottom, 24)
            }
            .ltPageBg()
            .navigationTitle("Body Stats")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAdd = true } label: {
                        Image(systemName: "plus").foregroundStyle(Color.accent)
                    }
                }
            }
            .sheet(isPresented: $showAdd) { AddBodyStatSheet(onSave: addEntry) }
            .onAppear { loadEntries() }
        }
    }

    private func addEntry(_ entry: BodyStatEntry) {
        entries.append(entry)
        entries.sort { $0.date < $1.date }
        save()
    }

    private func shortDate(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "d/M"; return f.string(from: d)
    }

    private func save() {
        if let data = try? encoder.encode(entries) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
    private func loadEntries() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let loaded = try? decoder.decode([BodyStatEntry].self, from: data) else { return }
        entries = loaded.sorted { $0.date < $1.date }
    }
}

// MARK: - Add Body Stat Sheet
struct AddBodyStatSheet: View {
    let onSave: (BodyStatEntry) -> Void
    @Environment(\.dismiss) var dismiss
    @State private var weightStr = ""
    @State private var fatStr    = ""
    @State private var notes     = ""
    @State private var date      = Date()

    var body: some View {
        NavigationStack {
            Form {
                Section("Weight") {
                    HStack {
                        TextField("e.g. 80.5", text: $weightStr)
                            .keyboardType(.decimalPad)
                        Text("kg").foregroundStyle(.secondary)
                    }
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                }
                Section("Body fat % (optional)") {
                    HStack {
                        TextField("e.g. 15.0", text: $fatStr).keyboardType(.decimalPad)
                        Text("%").foregroundStyle(.secondary)
                    }
                }
                Section("Notes") {
                    TextField("Optional…", text: $notes, axis: .vertical).lineLimit(2...4)
                }
            }
            .navigationTitle("Log Stats").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let weight = Double(weightStr) else { return }
                        onSave(BodyStatEntry(date: date, weightKg: weight,
                                             bodyFatPct: Double(fatStr), notes: notes))
                        dismiss()
                    }.disabled(weightStr.isEmpty || Double(weightStr) == nil)
                }
            }
        }
    }
}
