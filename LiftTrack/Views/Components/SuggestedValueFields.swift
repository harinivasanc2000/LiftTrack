import SwiftUI

/// Numeric field that shows a light “ghost” suggestion until the user edits the value.
struct SuggestedWeightField: View {
    @Binding var value: Double
    let suggested: Double
    var width: CGFloat = 60
    var height: CGFloat = 36

    @FocusState private var focused: Bool
    @State private var userEdited = false

    private var showsGhost: Bool {
        !focused && !userEdited && value == 0 && suggested > 0
    }

    var body: some View {
        ZStack {
            if showsGhost {
                Text(format(suggested))
                    .font(.system(size: 18, weight: .regular, design: .rounded))
                    .foregroundStyle(Color.primary.opacity(0.22))
                    .allowsHitTesting(false)
            }

            TextField("0", value: $value, format: .number)
                .keyboardType(.decimalPad)
                .focused($focused)
                .font(.system(size: 18, weight: showsGhost ? .regular : .bold, design: .rounded))
                .foregroundStyle(showsGhost ? Color.clear : .primary)
                .multilineTextAlignment(.center)
                .onChange(of: value) { _, new in
                    if new != 0 { userEdited = true }
                }
        }
        .frame(width: width, height: height)
        .background(Color.primary.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private func format(_ v: Double) -> String {
        v.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(v))" : String(format: "%.1f", v)
    }
}

struct SuggestedRepsField: View {
    @Binding var value: Int
    let suggested: Int
    var width: CGFloat = 60
    var height: CGFloat = 36

    @FocusState private var focused: Bool
    @State private var userEdited = false

    private var showsGhost: Bool {
        !focused && !userEdited && value == 0 && suggested > 0
    }

    var body: some View {
        ZStack {
            if showsGhost {
                Text("\(suggested)")
                    .font(.system(size: 18, weight: .regular, design: .rounded))
                    .foregroundStyle(Color.primary.opacity(0.22))
                    .allowsHitTesting(false)
            }

            TextField("0", value: $value, format: .number)
                .keyboardType(.numberPad)
                .focused($focused)
                .font(.system(size: 18, weight: showsGhost ? .regular : .bold, design: .rounded))
                .foregroundStyle(showsGhost ? Color.clear : .primary)
                .multilineTextAlignment(.center)
                .onChange(of: value) { _, new in
                    if new != 0 { userEdited = true }
                }
        }
        .frame(width: width, height: height)
        .background(Color.primary.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

extension WorkoutSet {
    mutating func applySuggestionsIfEmpty() {
        if weight == 0, suggestedWeight > 0 { weight = suggestedWeight }
        if reps == 0, suggestedReps > 0 { reps = suggestedReps }
    }

    mutating func fillSuggestions(from name: String, dataStore: DataStore, after last: WorkoutSet?) {
        exerciseName = name
        type = last?.type ?? .working
        suggestedReps = last?.reps ?? 10

        let baseWeight = last?.weight ?? dataStore.maxPR(for: name)
        if SubscriptionTier.current.hasMLRecommendations, let last, last.weight > 0 {
            suggestedWeight = MLRecommendationService.suggestedNextWeight(
                lastWeight: last.weight,
                lastReps: last.reps,
                targetReps: suggestedReps
            )
        } else {
            suggestedWeight = WeightSuggestionService.suggestedWeight(
                for: name,
                currentWeight: max(baseWeight, last?.weight ?? 0),
                targetType: type,
                dataStore: dataStore
            )
        }
        if suggestedWeight <= 0 { suggestedWeight = max(baseWeight, 20) }
    }
}
