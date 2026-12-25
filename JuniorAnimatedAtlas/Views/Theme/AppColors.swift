//
//  AppColors.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 30/11/26.
//

import SwiftUI

extension Color {
    
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    static let appBackground = Color(
//        red: 250.0 / 255.0,
//        green: 236.0 / 255.0,
//        blue: 224.0 / 255.0
        red: 238.0 / 255.0,
        green: 244.0 / 255.0,
        blue: 248.0 / 255.0
    )

    static let appRed = Color(
        red: 229.0 / 255.0,
        green: 27.0 / 255.0,
        blue: 43.0 / 255.0
    )
    
    static let appBlue = Color(
        red: 0 / 255.0,
        green: 108.0 / 255.0,
        blue: 251.0 / 255.0
    )

    static let appTeal = Color(
        red: 0.0 / 255.0,
        green: 143.0 / 255.0,
        blue: 131.0 / 255.0
    )
}
