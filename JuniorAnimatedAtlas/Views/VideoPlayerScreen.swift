//
//  VideoPlayerScreen.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 30/12/26.
//



import SwiftUI
import AVKit
import UIKit

struct VideoPlayerScreen: View {
    let videoURL: URL

    @Environment(\.dismiss) private var dismiss
    @State private var player: AVPlayer?

    @State private var isScreenCaptured = UIScreen.main.isCaptured
    @State private var wasPlayingBeforeCapture = false
    @State private var screenshotDetected = false
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()

            if let player {
                VideoPlayer(player: player)
                    .ignoresSafeArea()
                    .onAppear {
                        if !isScreenCaptured {
                            player.play()
                        }
                    }
            } else {
                ProgressView("Preparing video...")
                    .tint(.white)
                    .foregroundColor(.white)
            }

            // Hide video whenever screen capture is active.
            if isScreenCaptured || screenshotDetected {
                Color.black
                    .ignoresSafeArea()
                    .overlay {
                        VStack(spacing: 12) {
                            Image(systemName: "video.slash.fill")
                                .font(.system(size: 40))

                            Text("Screen recording is not allowed")
                                .font(.headline)

                            Text("Please stop screen recording to continue watching.")
                                .font(.subheadline)
                                .multilineTextAlignment(.center)
                        }
                        .foregroundColor(.white)
                        .padding()
                    }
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

            isScreenCaptured = UIScreen.main.isCaptured
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: UIScreen.capturedDidChangeNotification
            )
        ) { _ in
            handleScreenCaptureChange()
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: UIApplication.userDidTakeScreenshotNotification
            )
        ) { _ in
            handleScreenshot()
        }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }

    private func handleScreenCaptureChange() {
        let captured = UIScreen.main.isCaptured

        isScreenCaptured = captured

        guard let player else { return }

        if captured {
            wasPlayingBeforeCapture =
                player.timeControlStatus == .playing

            player.pause()
        } else if wasPlayingBeforeCapture {
            player.play()
            wasPlayingBeforeCapture = false
        }
    }
    
    private func handleScreenshot() {
        guard let player else { return }

        // Pause playback after screenshot detection.
        player.pause()

        // Show the existing capture protection overlay.
        isScreenCaptured = true

        wasPlayingBeforeCapture = false
        
        /*
         player?.pause()
         screenshotDetected = true
         wasPlayingBeforeCapture = false
         */
    }
}
