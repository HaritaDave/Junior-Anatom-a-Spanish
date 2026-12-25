//
//  FocusTitleView.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 30/11/26.
//


import SwiftUI

struct FocusTitleView: View {
    var title: String

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var titleFontSize: CGFloat {
        horizontalSizeClass == .regular ? 25 : 20
    }

    private var verticalPadding: CGFloat {
        horizontalSizeClass == .regular ? 21 : 18
    }

    var body: some View {
        Text(title)
            .font(.system(size: titleFontSize, weight: .bold))
            .foregroundColor(Color(hex: 0x191919))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .padding(.vertical, verticalPadding)
            .background(Color.white)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(Color.black.opacity(0.08))
                    .frame(height: 1)
            }
    }
}

