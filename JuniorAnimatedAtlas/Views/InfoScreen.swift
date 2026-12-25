//
//  InfoScreen.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 02/12/26.
//




import SwiftUI

struct InfoScreen: View {
    @ObservedObject var appState: AppState

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.white.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .center, spacing: 22) {

                    // Focus Medica logo
                    Image("launch_image")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 120, height: 120)
                        .padding(.top, 40)

                    // Root course title from database.json
                    Text(appState.rootCourse?.title ?? "")
                        .font(.system(size: 25, weight: .bold, design: .serif))
                        .foregroundColor(
                            Color(red: 0.08, green: 0.15, blue: 0.29)
                        )
                        .multilineTextAlignment(.center)

                    // Root course description from database.json
                    Text(appState.rootCourse?.description ?? "")
                        .font(.system(size: 16))
                        .foregroundColor(
                            Color(red: 0.38, green: 0.45, blue: 0.59)
                        )
                        .multilineTextAlignment(.center)
                        .lineSpacing(7)
                        .fixedSize(horizontal: false, vertical: true)

                    // Copyright
                    Text("Copyright © Focus Medica. All rights reserved.")
                        .font(.system(size: 13))
                        .foregroundColor(
                            Color(red: 0.38, green: 0.45, blue: 0.59)
                        )
                        .multilineTextAlignment(.center)
                        .padding(.top, 24)
                        .padding(.bottom, 32)
                }
                .padding(.horizontal, 28)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }

            // Close button
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(
                        Color(red: 0.38, green: 0.45, blue: 0.59)
                    )
                    .frame(width: 38, height: 38)
                    .background(
                        Color(red: 0.95, green: 0.96, blue: 0.98)
                    )
                    .clipShape(Circle())
            }
            .padding(.top, 12)
            .padding(.trailing, 16)
        }
    }
}
