import SwiftUI

struct ContentView: View {
    // This pulls in your state, just like st.session_state
    @EnvironmentObject var dataStore: DataStore
    
    var body: some View {
        NavigationView {
            List {
                // MARK: - Dashboard Section
                Section(header: Text("Overview")) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Current Streak")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("\(dataStore.currentStreak) Days")
                                .font(.headline)
                        }
                        
                        Spacer()
                        
                        VStack(alignment: .trailing) {
                            Text("Total Volume")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            // Formats the double to 0 decimal places
                            Text("\(dataStore.totalVolumeAllTime, specifier: "%.0f") kg")
                                .font(.headline)
                        }
                    }
                }
                
                // MARK: - Quick Actions
                Section {
                    Button(action: {
                        // Logic to start a new workout would go here
                        print("Start Workout tapped")
                    }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Start New Workout")
                        }
                        .foregroundColor(.blue)
                        .font(.headline)
                    }
                }
                
                // MARK: - Recent Sessions (Like a Pandas DataFrame display)
                Section(header: Text("Recent Sessions")) {
                    if dataStore.workoutSessions.isEmpty {
                        Text("No workouts yet. Go lift!")
                            .foregroundColor(.secondary)
                    } else {
                        // Iterates through your sessions array
                        ForEach(dataStore.workoutSessions) { session in
                            VStack(alignment: .leading) {
                                Text(session.name)
                                    .font(.subheadline)
                                    .bold()
                                Text("Volume: \(session.totalVolume, specifier: "%.0f") kg")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("LiftTrack")
        }
    }
}
