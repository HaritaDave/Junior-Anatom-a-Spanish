//
//  FocusLogoView.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 02/12/26.
//


import SwiftUI

struct FocusLogoView: View {

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    // MARK: - Logo Dimensions

    private var logoWidth: CGFloat {
        horizontalSizeClass == .regular ? 180 : 145
    }

    private var logoHeight: CGFloat {
        horizontalSizeClass == .regular ? 50 : 40
    }

    // MARK: - Body

    var body: some View {
        Image("focus_logo")
            .resizable()
            .scaledToFit()
            .frame(
                width: logoWidth,
                height: logoHeight
            )
    }
}
