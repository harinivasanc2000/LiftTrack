import SwiftUI

// SetRowView — used in plan builder / edit screens (not the live workout)
struct SetRowView: View {
    @Binding var set: WorkoutSet

    private var accentColor: Color {
        switch set.type {
        case .warmup:  return .lt_amber
        case .working: return .accent
        case .failure: return .lt_red
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            AccentBar(color: accentColor)

            Menu {
                ForEach(SetType.allCases) { t in Button(t.rawValue) { set.type = t } }
            } label: {
                Text(set.type.rawValue)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(accentColor)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(accentColor.opacity(0.1))
                    .clipShape(Capsule())
            }

            Spacer()

            HStack(spacing: 3) {
                TextField("0", value: $set.weight, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .frame(width: 52)
                Text("kg").font(.caption).foregroundStyle(.secondary)
            }

            HStack(spacing: 3) {
                TextField("0", value: $set.reps, format: .number)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .frame(width: 36)
                Text("reps").font(.caption).foregroundStyle(.secondary)
            }

            Button(action: { set.isDone.toggle() }) {
                Image(systemName: set.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(set.isDone ? Color.lt_green : Color.primary.opacity(0.25))
            }
            .buttonStyle(LTButtonStyle())
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(set.isDone ? Color.lt_green.opacity(0.06) : Color.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: LT.r2))
    }
}
