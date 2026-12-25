//
//  VideoPlayerScreen.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 30/12/26.
//



import SwiftUI
import AVKit

struct VideoPlayerScreen: View {
    let videoURL: URL

    @Environment(\.dismiss) private var dismiss
    @State private var player: AVPlayer?

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()

            if let player {
                VideoPlayer(player: player)
                    .ignoresSafeArea()
                    .onAppear {
                        player.play()
                    }
            } else {
                ProgressView("Preparing video...")
                    .tint(.white)
                    .foregroundColor(.white)
            }

            CloseButton {
                player?.pause()
                dismiss()
            }
            .padding(.top, 12)
            .padding(.trailing, 16)
        }
        .onAppear {
            player = AVPlayer(url: videoURL)
        }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }
}
