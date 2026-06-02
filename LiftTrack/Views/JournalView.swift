import SwiftUI

struct JournalView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var selectedDate = Date()
    @State private var showing: WorkoutSession?
    @State private var showCSVImport = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                CleanHorizontalCalendar(selectedDate: $selectedDate, sessions: dataStore.workoutSessions)
                    .padding(.bottom, 10)
                    .background(Color.cardBg)
                    .overlay(alignment: .bottom) { LTDivider() }

                let daySessions = sessionsFor(selectedDate)
                ScrollView {
                    LazyVStack(spacing: 12) {
                        if daySessions.isEmpty {
                            LTEmptyState(icon: "bed.double.fill", title: "Rest Day", subtitle: "No workouts logged today.")
                                .padding(.top, 40)
                        } else {
                            ForEach(daySessions) { s in
                                JournalRow(session: s).onTapGesture { showing = s }
                            }
                        }
                    }
                    .padding(LT.pad)
                }
                .ltPageBg()
            }
            .navigationTitle("Journal")
            .toolbar {
                if SubscriptionTier.current.hasCSVImport {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Import") { showCSVImport = true }
                            .font(.system(size: 15, weight: .semibold))
                    }
                }
            }
            .sheet(item: $showing) { s in
                EditWorkoutView(session: s).environmentObject(dataStore)
            }
            .sheet(isPresented: $showCSVImport) {
                CSVImportSheet().environmentObject(dataStore)
            }
        }
    }

    private func sessionsFor(_ date: Date) -> [WorkoutSession] {
        dataStore.workoutSessions.filter { Calendar.current.isDate($0.startDate, inSameDayAs: date) }
    }
}

// MARK: - Clean Horizontal Calendar
struct CleanHorizontalCalendar: View {
    @Binding var selectedDate: Date
    let sessions: [WorkoutSession]
    
    private var dates: [Date] {
        (-7...7).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: Date()) }
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            ScrollViewReader { proxy in
                HStack(spacing: 12) {
                    ForEach(dates, id: \.self) { date in
                        let isSelected = Calendar.current.isDate(date, inSameDayAs: selectedDate)
                        let hasWorkout = sessions.contains { Calendar.current.isDate($0.startDate, inSameDayAs: date) }
                        
                        Button(action: { withAnimation { selectedDate = date } }) {
                            VStack(spacing: 8) {
                                Text(dayOfWeek(date))
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(isSelected ? .white : .secondary)
                                
                                Text(dayOfMonth(date))
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(isSelected ? .white : .primary)
                                
                                Circle()
                                    .fill(hasWorkout ? (isSelected ? .white : Color.accent) : Color.clear)
                                    .frame(width: 6, height: 6)
                            }
                            .frame(width: 48, height: 72)
                            .background(isSelected ? Color.accent : Color.primary.opacity(0.05))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .id(date)
                    }
                }
                .padding(.horizontal, LT.pad)
                .padding(.top, 10)
                .onAppear {
                    proxy.scrollTo(dates.first { Calendar.current.isDateInToday($0) }, anchor: .center)
                }
            }
        }
    }
    
    private func dayOfWeek(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "EEE"; return f.string(from: d).uppercased()
    }
    private func dayOfMonth(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "d"; return f.string(from: d)
    }
}

// MARK: - Clean Journal Row
struct JournalRow: View {
    @EnvironmentObject var dataStore: DataStore
    let session: WorkoutSession
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(session.name).font(.headline)
                Spacer()
                Text(WeightFormat.volume(session.totalVolume, unit: dataStore.weightUnit))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            LTDivider()
            
            let preview = session.entries.prefix(3)
            ForEach(preview) { entry in
                HStack {
                    Text("\(entry.sets.count)x").font(.caption).foregroundStyle(Color.accent).bold()
                    Text(entry.exercise.name).font(.subheadline)
                    Spacer()
                }
            }
            if session.entries.count > 3 {
                Text("+ \(session.entries.count - 3) more").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(Color.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: LT.r))
        .overlay(RoundedRectangle(cornerRadius: LT.r).stroke(Color.primary.opacity(0.05), lineWidth: 1))
    }
}
