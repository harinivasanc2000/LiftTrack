import SwiftUI

struct PlateCalculatorSheet: View {
    @Environment(\.dismiss) var dismiss
    @State private var target: Double = 100
    @State private var barWeight: Double = 20

    private var result: PlateCalculator.PlateSet {
        PlateCalculator.calculate(targetWeight: target, barWeight: barWeight)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Input
                VStack(spacing: 16) {
                    VStack(spacing: 6) {
                        Text("Target weight").font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary).tracking(0.6)
                        Text("\(Int(target)) kg")
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.accent)
                        Slider(value: $target, in: Double(barWeight)...300, step: 2.5)
                            .tint(Color.accent)
                    }

                    HStack(spacing: 12) {
                        ForEach([20.0, 15.0, 10.0], id: \.self) { bar in
                            Button("Bar: \(Int(bar)) kg") { barWeight = bar }
                                .font(.system(size: 12, weight: .medium))
                                .padding(.horizontal, 12).padding(.vertical, 6)
                                .background(barWeight == bar ? Color.accent : Color.primary.opacity(0.08))
                                .foregroundStyle(barWeight == bar ? .white : .primary)
                                .clipShape(Capsule())
                                .buttonStyle(LTButtonStyle())
                        }
                    }
                }
                .ltCard()
                .padding(LT.pad)

                LTDivider()

                ScrollView {
                    VStack(spacing: 16) {
                        // Visual bar
                        BarVisualizer(plates: result.perSide, barWeight: barWeight)
                            .frame(height: 80)
                            .padding(.top, 8)

                        // Plate list
                        if result.perSide.isEmpty {
                            Text(result.achievable ? "Just the bar (\(Int(barWeight)) kg)" : "Cannot achieve this weight")
                                .font(.subheadline).foregroundStyle(.secondary)
                                .padding(.top, 8)
                        } else {
                            VStack(spacing: 0) {
                                HStack {
                                    Text("PLATE").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary).tracking(0.8)
                                    Spacer()
                                    Text("PER SIDE").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary).tracking(0.8)
                                    Spacer()
                                    Text("TOTAL").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary).tracking(0.8)
                                }
                                .padding(.horizontal, LT.pad).padding(.vertical, 8)

                                ForEach(result.perSide, id: \.0) { plate, count in
                                    HStack {
                                        PlateCircle(weight: plate)
                                        Text("\(String(format: "%.2g", plate)) kg")
                                            .font(.system(size: 15, weight: .medium))
                                        Spacer()
                                        Text("×\(count)")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(Color.accent)
                                        Spacer()
                                        Text("\(String(format: "%.2g", plate * Double(count) * 2)) kg")
                                            .font(.system(size: 13)).foregroundStyle(.secondary)
                                    }
                                    .padding(.horizontal, LT.pad).padding(.vertical, 10)
                                    LTDivider().padding(.horizontal, LT.pad)
                                }
                            }
                            .background(Color.cardBg)
                            .clipShape(RoundedRectangle(cornerRadius: LT.r))
                            .padding(.horizontal, LT.pad)
                        }

                        // Summary
                        HStack(spacing: 10) {
                            LTStatChip(label: "Target",  value: "\(Int(target)) kg")
                            LTStatChip(label: "Loaded",  value: "\(String(format: "%.1f", result.totalWeight)) kg")
                            LTStatChip(label: "Bar",     value: "\(Int(barWeight)) kg")
                        }
                        .padding(.horizontal, LT.pad)
                        .padding(.bottom, 24)
                    }
                }
                .ltPageBg()
            }
            .ltPageBg()
            .navigationTitle("Plate Calculator")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
        }
    }
}

// MARK: - Bar Visualizer
private struct BarVisualizer: View {
    let plates: [(Double, Int)]
    let barWeight: Double

    // Colour by plate size
    private func plateColor(_ w: Double) -> Color {
        switch w {
        case 25:   return Color(red: 0.85, green: 0.2, blue: 0.2)   // red
        case 20:   return Color(red: 0.2,  green: 0.4, blue: 0.85)  // blue
        case 15:   return Color(red: 0.9,  green: 0.65, blue: 0.1)  // yellow
        case 10:   return Color(red: 0.2,  green: 0.7, blue: 0.4)   // green
        case 5:    return Color(red: 0.55, green: 0.35, blue: 0.8)  // purple
        default:   return Color.primary.opacity(0.4)
        }
    }
    private func plateWidth(_ w: Double) -> CGFloat {
        switch w {
        case 25, 20: return 16
        case 15, 10: return 13
        default:     return 10
        }
    }
    private func plateHeight(_ w: Double) -> CGFloat {
        switch w {
        case 25, 20: return 62
        case 15, 10: return 52
        case 5:      return 44
        default:     return 36
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            Spacer()
            // Left collar
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.primary.opacity(0.15))
                .frame(width: 10, height: 22)

            // Left plates (reversed so largest is outermost)
            HStack(spacing: 2) {
                ForEach(plates.reversed(), id: \.0) { plate, count in
                    ForEach(0..<count, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(plateColor(plate))
                            .frame(width: plateWidth(plate), height: plateHeight(plate))
                    }
                }
            }

            // Bar sleeve
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.primary.opacity(0.3))
                .frame(width: 60, height: 12)

            // Bar centre label
            Text("\(Int(barWeight))kg")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Color.primary.opacity(0.5))
                .frame(width: 40, height: 12)
                .background(Color.primary.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 2))

            RoundedRectangle(cornerRadius: 2)
                .fill(Color.primary.opacity(0.3))
                .frame(width: 60, height: 12)

            // Right plates
            HStack(spacing: 2) {
                ForEach(plates, id: \.0) { plate, count in
                    ForEach(0..<count, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(plateColor(plate))
                            .frame(width: plateWidth(plate), height: plateHeight(plate))
                    }
                }
            }

            // Right collar
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.primary.opacity(0.15))
                .frame(width: 10, height: 22)

            Spacer()
        }
    }
}

private struct PlateCircle: View {
    let weight: Double
    private var color: Color {
        switch weight {
        case 25:  return Color(red: 0.85, green: 0.2, blue: 0.2)
        case 20:  return Color(red: 0.2, green: 0.4, blue: 0.85)
        case 15:  return Color(red: 0.9, green: 0.65, blue: 0.1)
        case 10:  return Color(red: 0.2, green: 0.7, blue: 0.4)
        case 5:   return Color(red: 0.55, green: 0.35, blue: 0.8)
        default:  return Color.primary.opacity(0.4)
        }
    }
    var body: some View {
        Circle().fill(color).frame(width: 22, height: 22)
    }
}
