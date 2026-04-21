import SwiftUI

struct PlateCalculatorSheet: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var dataStore: DataStore
    
    @State private var target: Double = 100
    @State private var barWeight: Double = 20

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(spacing: 24) {
                    VStack(spacing: 6) {
                        Text("Target weight").font(.system(size: 14, weight: .semibold)).foregroundStyle(.secondary).tracking(0.6)
                        TextField("100", value: $target, format: .number)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 56, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.accent)
                            .multilineTextAlignment(.center)
                        
                        HStack(spacing: 12) {
                            ForEach([20.0, 15.0, 10.0], id: \.self) { bar in
                                Button("Bar: \(Int(bar)) kg") { barWeight = bar }
                                    .font(.system(size: 12, weight: .bold))
                                    .padding(.horizontal, 16).padding(.vertical, 8)
                                    .background(barWeight == bar ? Color.accent : Color.primary.opacity(0.08))
                                    .foregroundStyle(barWeight == bar ? .white : .primary)
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.top, 10)
                    }
                    .padding(.top, 40)
                    
                    let loadedPlates = PlateCalculator.calculate(targetWeight: target, barWeight: barWeight, availablePlates: dataStore.availablePlates)
                    VisualBarbell(plates: loadedPlates)
                        .frame(height: 140)
                    
                    if loadedPlates.isEmpty {
                        Text("Empty Bar").font(.headline).foregroundStyle(.secondary)
                    } else {
                        HStack(spacing: 12) {
                            ForEach(loadedPlates, id: \.0) { weight, count, color in
                                VStack {
                                    Text("\(count)x").font(.caption).foregroundStyle(.secondary)
                                    Text("\(weight, specifier: "%.1f")").font(.headline).foregroundStyle(color)
                                }
                            }
                        }
                    }
                }
                
                Spacer()
                
                // Plate Toggles (Same Screen)
                VStack(alignment: .leading, spacing: 10) {
                    Text("Available Plates")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, LT.pad)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach($dataStore.availablePlates) { $plate in
                                Button(action: {
                                    plate.isEnabled.toggle()
                                    dataStore.savePlates()
                                }) {
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(Color(hex: plate.colorHex))
                                            .frame(width: 14, height: 14)
                                            .overlay(Circle().stroke(Color.primary.opacity(0.2), lineWidth: 1))
                                        Text("\(plate.weight, specifier: "%.1f")")
                                            .font(.system(size: 14, weight: .semibold))
                                    }
                                    .padding(.horizontal, 12).padding(.vertical, 8)
                                    .background(plate.isEnabled ? Color.primary.opacity(0.1) : Color.clear)
                                    .foregroundStyle(plate.isEnabled ? .primary : .secondary)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(Color.primary.opacity(0.1), lineWidth: 1))
                                }
                            }
                        }
                        .padding(.horizontal, LT.pad)
                    }
                }
                .padding(.bottom, 30)
            }
            .navigationTitle("Calculator")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.font(.headline).foregroundStyle(Color.accent)
                }
            }
        }
    }
}

// MARK: - Visual Barbell Drawing
struct VisualBarbell: View {
    let plates: [(Double, Int, Color)]
    
    var body: some View {
        HStack(spacing: 0) {
            Spacer()
            RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.15)).frame(width: 10, height: 22)
            RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.3)).frame(width: 60, height: 12)
            
            HStack(spacing: 2) {
                ForEach(plates, id: \.0) { weight, count, color in
                    ForEach(0..<count, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 4)
                            .fill(color)
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.black.opacity(0.2), lineWidth: 1))
                            .frame(width: plateWidth(weight), height: plateHeight(weight))
                    }
                }
            }
            RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.15)).frame(width: 10, height: 22)
            Spacer()
        }
    }
    
    private func plateHeight(_ w: Double) -> CGFloat {
        if w >= 20 { return 120 }
        if w >= 15 { return 100 }
        if w >= 10 { return 80 }
        if w >= 5  { return 60 }
        return 40
    }
    private func plateWidth(_ w: Double) -> CGFloat {
        if w >= 20 { return 24 }
        if w >= 10 { return 18 }
        return 12
    }
}
