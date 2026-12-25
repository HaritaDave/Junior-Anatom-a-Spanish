//
//  CloseButton.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 02/12/26.
//



import SwiftUI

struct CloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.black)
                .frame(width: 42, height: 42)
                .background(Color.white.opacity(0.95))
                .clipShape(Circle())
                .shadow(color: .black.opacity(0.15), radius: 4)
        }
        .buttonStyle(.plain)
    }
}
