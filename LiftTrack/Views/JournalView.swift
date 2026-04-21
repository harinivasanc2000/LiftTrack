import SwiftUI

struct JournalView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var selectedDate = Date()
    @State private var showing: WorkoutSession?
    @State private var showVolumeChart = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                CompactCalendar(selected: $selectedDate, sessions: dataStore.workoutSessions)
                    .padding(LT.pad)
                    .background(Color.cardBg)
                    .overlay(alignment: .bottom) { LTDivider() }

                let daySessions = sessionsFor(selectedDate)
                ScrollView {
                    LazyVStack(spacing: 10) {
                        if daySessions.isEmpty {
                            LTEmptyState(icon: "figure.strengthtraining.traditional",
                                         title: "Rest day",
                                         subtitle: "No sessions on this date")
                        } else {
                            ForEach(daySessions) { s in
                                JournalRow(session: s).onTapGesture { showing = s }
                            }
                        }

                        // Volume trend mini chart
                        if !dataStore.workoutSessions.isEmpty && showVolumeChart {
                            volumeTrendCard
                        }
                    }
                    .padding(LT.pad)
                }
                .ltPageBg()
            }
            .navigationTitle("Journal")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { withAnimation(.easeOut(duration: 0.2)) { showVolumeChart.toggle() } }) {
                        Image(systemName: showVolumeChart ? "chart.bar.fill" : "chart.bar")
                            .foregroundStyle(Color.accent)
                    }
                }
            }
            .sheet(item: $showing) { SessionDetailView(session: $0) }
        }
    }

    private func sessionsFor(_ date: Date) -> [WorkoutSession] {
        let cal = Calendar.current
        return dataStore.workoutSessions.filter { cal.isDate($0.startDate, inSameDayAs: date) }
    }

    private var volumeTrendCard: some View {
        let last8 = Array(dataStore.workoutSessions.prefix(8).reversed())
        let vols   = last8.map(\.totalVolume)
        let dates  = last8.map { shortDate($0.startDate) }
        return VStack(alignment: .leading, spacing: 10) {
            LTSectionHeader(title: "Volume Trend (last 8)")
            SimpleBarChart(values: vols, labels: dates).frame(height: 100)
        }
        .ltCard()
    }

    private func shortDate(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "d/M"; return f.string(from: d)
    }
}

// MARK: - Compact Calendar (unchanged)
struct CompactCalendar: View {
    @Binding var selected: Date
    let sessions: [WorkoutSession]
    private let cal = Calendar.current
    private let colLabels = ["M","T","W","T","F","S","S"]

    private var sessionDays: Set<Int> {
        Set(sessions.map { cal.startOfDay(for: $0.startDate).hashValue })
    }
    private static let monthFmt: DateFormatter = { let f = DateFormatter(); f.dateFormat = "MMMM yyyy"; return f }()

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Button(action: { shift(-1) }) {
                    Image(systemName: "chevron.left").font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.accent).frame(width: 30, height: 30)
                        .background(Color.accent.opacity(0.1)).clipShape(Circle())
                }
                Spacer()
                Text(Self.monthFmt.string(from: selected)).font(.system(size: 15, weight: .semibold))
                Spacer()
                Button(action: { shift(1) }) {
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.accent).frame(width: 30, height: 30)
                        .background(Color.accent.opacity(0.1)).clipShape(Circle())
                }
            }
            HStack(spacing: 0) {
                ForEach(colLabels, id: \.self) { l in
                    Text(l).font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }
            let days = daysInMonth()
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 4) {
                ForEach(days.indices, id: \.self) { i in
                    if let date = days[i] {
                        DayCell(date: date,
                                isToday:    cal.isDateInToday(date),
                                isSelected: cal.isDate(date, inSameDayAs: selected),
                                hasSession: sessionDays.contains(cal.startOfDay(for: date).hashValue))
                        .onTapGesture { selected = date }
                    } else { Color.clear.frame(height: 34) }
                }
            }
        }
    }
    private func shift(_ v: Int) { if let d = cal.date(byAdding: .month, value: v, to: selected) { selected = d } }
    private func daysInMonth() -> [Date?] {
        guard let interval = cal.dateInterval(of: .month, for: selected),
              let wk = cal.dateInterval(of: .weekOfMonth, for: interval.start) else { return [] }
        var out: [Date?] = []
        for off in 0..<42 {
            if let d = cal.date(byAdding: .day, value: off, to: wk.start) {
                out.append((d >= interval.start && d < interval.end) ? d : nil)
            }
        }
        return out
    }
}

struct DayCell: View {
    let date: Date; let isToday: Bool; let isSelected: Bool; let hasSession: Bool
    private let cal = Calendar.current
    var body: some View {
        ZStack {
            if isSelected { Circle().fill(Color.accent).frame(width: 32, height: 32) }
            else if isToday { Circle().stroke(Color.accent, lineWidth: 1.5).frame(width: 32, height: 32) }
            VStack(spacing: 1) {
                Text("\(cal.component(.day, from: date))")
                    .font(.system(size: 13, weight: isSelected || isToday ? .semibold : .regular))
                    .foregroundStyle(isSelected ? .white : .primary)
                if hasSession && !isSelected { Circle().fill(Color.accent).frame(width: 4, height: 4) }
                else { Color.clear.frame(width: 4, height: 4) }
            }
        }
        .frame(height: 34)
    }
}

struct JournalRow: View {
    @EnvironmentObject var dataStore: DataStore
    let session: WorkoutSession
    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 2).fill(Color.accent).frame(width: 4).frame(height: 52)
            VStack(alignment: .leading, spacing: 5) {
                Text(session.name).font(.system(size: 15, weight: .semibold))
                HStack(spacing: 8) {
                    Label("\(session.entries.count) exercises", systemImage: "list.bullet")
                    Label("\(Int(session.totalVolume)) kg", systemImage: "scalemass")
                    if let d = session.duration { Label(formatDur(d), systemImage: "clock") }
                }.font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if let mood = session.mood { Text(mood.emoji).font(.title3) }
            Image(systemName: "chevron.right").font(.system(size: 11, weight: .medium)).foregroundStyle(.tertiary)
        }
        .ltCard(padding: 14)
    }
    private func formatDur(_ s: TimeInterval) -> String { let m = Int(s)/60; return m >= 60 ? "\(m/60)h \(m%60)m" : "\(m)m" }
}

// MARK: - Session Detail
struct SessionDetailView: View {
    @EnvironmentObject var dataStore: DataStore
    @Environment(\.dismiss) var dismiss
    let session: WorkoutSession
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    HStack(spacing: 10) {
                        LTStatChip(label: "Volume",    value: "\(Int(session.totalVolume)) kg")
                        LTStatChip(label: "Exercises", value: "\(session.entries.count)")
                        if let d = session.duration { LTStatChip(label: "Duration", value: formatDur(d)) }
                        if let e = session.energyLevel { LTStatChip(label: "Energy", value: "\(e)/5") }
                    }
                    ForEach(session.entries.sorted { $0.order < $1.order }) { SessionExerciseCard(entry: $0) }
                    if !session.notes.isEmpty {
                        VStack(alignment: .leading, spacing: 6) { LTSectionHeader(title: "Notes"); Text(session.notes).font(.subheadline).foregroundStyle(.secondary) }.ltCard()
                    }
                    if !session.quickInsights.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            LTSectionHeader(title: "Insights")
                            ForEach(session.quickInsights, id: \.self) { Text($0).font(.subheadline) }
                        }.ltCard()
                    }
                    Color.clear.frame(height: 8)
                }.padding(LT.pad)
            }
            .ltPageBg()
            .navigationTitle(session.name).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
        }
    }
    private func formatDur(_ s: TimeInterval) -> String { let m = Int(s)/60; return m >= 60 ? "\(m/60)h\(m%60)m" : "\(m)m" }
}

struct SessionExerciseCard: View {
    @EnvironmentObject var dataStore: DataStore
    let entry: WorkoutEntry
    private func setColor(_ t: SetType) -> Color { t == .warmup ? .lt_amber : t == .failure ? .lt_red : .accent }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(entry.exercise.name).font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.accent)
                Spacer()
                Text("\(Int(entry.totalVolume)) kg").font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
            }
            ForEach(Array(entry.sets.enumerated()), id: \.element.id) { i, set in
                HStack(spacing: 8) {
                    Text(set.type == .warmup ? "W" : set.type == .failure ? "F" : "\(i+1)")
                        .font(.system(size: 11, weight: .bold)).foregroundStyle(setColor(set.type))
                        .frame(width: 20, height: 20).background(setColor(set.type).opacity(0.12)).clipShape(Circle())
                    Text("\(set.reps) × \(String(format: "%.1f", set.weight)) kg").font(.system(size: 13))
                    Spacer()
                    if set.isDone { Image(systemName: "checkmark.circle.fill").font(.system(size: 13)).foregroundStyle(Color.lt_green) }
                }
            }
        }
        .ltCard(padding: 14)
    }
}
