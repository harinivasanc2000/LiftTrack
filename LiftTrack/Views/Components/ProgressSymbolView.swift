//
//  ProgressSymbolView.swift
//  LiftTrack
//

import SwiftUI

/// Icon that fills from bottom based on progress (e.g. 85% lit = 85% toward goal). No progress bar.
struct ProgressSymbolView: View {
    let symbol: String
    let progress: Double // 0...1
    let size: CGFloat
    
    init(symbol: String, progress: Double, size: CGFloat = 48) {
        self.symbol = symbol
        self.progress = max(0, min(1, progress))
        self.size = size
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.9))
                .foregroundStyle(.gray.opacity(0.35))
            
            Image(systemName: symbol)
                .font(.system(size: size * 0.9))
                .foregroundStyle(Color("AccentOrange"))
                .mask(
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        Rectangle()
                            .fill(.white)
                            .frame(height: max(1, size * progress))
                    }
                )
        }
        .frame(width: size, height: size)
    }
}
