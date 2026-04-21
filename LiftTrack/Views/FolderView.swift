import SwiftUI

struct FolderView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var showNewFolder = false
    @State private var selected: RoutineFolder?

    var body: some View {
        Group {
            if dataStore.folders.isEmpty {
                LTEmptyState(icon: "folder", title: "No Folders",
                             subtitle: "Group your routines into folders.")
                    .padding(LT.pad)
            } else {
                List {
                    ForEach(dataStore.folders) { folder in
                        FolderRow(folder: folder).onTapGesture { selected = folder }
                            .listRowBackground(Color.cardBg)
                    }
                    .onDelete { dataStore.folders.remove(atOffsets: $0); dataStore.saveFolders() }
                }
                .listStyle(.plain)
            }
        }
        .ltPageBg()
        .navigationTitle("Folders")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: { if dataStore.canAddFolder { showNewFolder = true } }) {
                    Image(systemName: "folder.badge.plus").foregroundStyle(Color.accent)
                }.disabled(!dataStore.canAddFolder)
            }
        }
        .sheet(isPresented: $showNewFolder) { NewFolderView() }
        .sheet(item: $selected)            { FolderDetailView(folder: $0) }
    }
}

struct FolderRow: View {
    let folder: RoutineFolder
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "folder.fill").foregroundStyle(Color.accent).font(.title3)
            VStack(alignment: .leading, spacing: 3) {
                Text(folder.name).font(.system(size: 15, weight: .semibold))
                HStack(spacing: 8) {
                    if let t = folder.trainingType { Text(t.rawValue).font(.caption).foregroundStyle(.secondary) }
                    Text("\(folder.routineIds.count) routines").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }
}

struct NewFolderView: View {
    @EnvironmentObject var dataStore: DataStore
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var selectedType: TrainingType?
    var body: some View {
        NavigationStack {
            Form {
                TextField("Folder Name", text: $name)
                Picker("Training Type (Optional)", selection: $selectedType) {
                    Text("None").tag(nil as TrainingType?)
                    ForEach(TrainingType.allCases) { Text($0.rawValue).tag($0 as TrainingType?) }
                }
            }
            .navigationTitle("New Folder").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { dataStore.addFolder(RoutineFolder(name: name, trainingType: selectedType)); dismiss() }
                    .disabled(name.isEmpty)
                }
            }
        }
    }
}

struct FolderDetailView: View {
    @EnvironmentObject var dataStore: DataStore
    @Environment(\.dismiss) var dismiss
    let folder: RoutineFolder
    var routines: [WorkoutPlan] { dataStore.workoutPlans.filter { folder.routineIds.contains($0.id) } }
    var body: some View {
        NavigationStack {
            List {
                if routines.isEmpty {
                    Text("No routines in this folder").foregroundStyle(.secondary)
                } else {
                    ForEach(routines) { Text($0.name) }
                }
            }
            .navigationTitle(folder.name)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
        }
    }
}
