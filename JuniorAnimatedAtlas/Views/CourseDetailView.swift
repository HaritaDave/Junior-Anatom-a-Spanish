//
//  CourseDetailView.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 24/11/26.
//

import SwiftUI
import AVKit
import MessageUI
import UIKit

struct CourseDetailView: View {

    let course: DownloadManifestCourse

    @ObservedObject var appState: AppState

    @Environment(\.dismiss) private var dismiss

    @State private var showVideoPlayer = false
    @State private var showHTMLTest = false
    @State private var showPreviewVideo = false
    
    @State private var showScreenRecordingAlert = false
    
    private var imageAssetName: String {
        let baseName = URL(fileURLWithPath: course.courseImage)
            .deletingPathExtension()
            .lastPathComponent

        return "\(baseName)_P"
    }
    
    @State private var showInfo = false
    @State private var showPrivacyPolicy = false
    @State private var showMailComposer = false
    @State private var showMailUnavailable = false

    private var isPurchased: Bool {
        appState.isPurchased(course)
    }

    private var isVideoDownloaded: Bool {
        appState.isVideoDownloaded(course)
    }

    private var isHTMLDownloaded: Bool {
        appState.isHTMLDownloaded(course)
    }

    private var isDownloadingVideo: Bool {
        appState.isDownloading(course.courseID, asset: .video)
    }

    private var isDownloadingHTML: Bool {
        appState.isDownloading(course.courseID, asset: .html)
    }
    
    private var screenRecordingAlert: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: "record.circle")
                    .font(.system(size: 42))
                    .foregroundColor(.red)

                Text("Screen Recording Detected")
                    .font(.headline)
                    .foregroundColor(.white)

                Text("Screen recording is not allowed while watching this video.")
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)

                Button {
                    showScreenRecordingAlert = false
                } label: {
                    Text("OK")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.red)
                        .clipShape(Capsule())
                }
                .padding(.top, 8)
            }
            .padding(24)
            .frame(maxWidth: 300)
            .background(Color.black)
            .clipShape(RoundedRectangle(cornerRadius: 22))
        }
        .transition(.opacity)
        .zIndex(100)
    }

    var body: some View {
        GeometryReader { geometry in

            let isWideLayout = geometry.size.width >= 700

            VStack(spacing: 0) {
                
                FocusHeaderView(
                    showsBackButton: true,
                    onBack: {
                        dismiss()
                    },
                    onInfo: {
                        showInfo = true
                    },
                    onPrivacyPolicy: {
                        showPrivacyPolicy = true
                    },
                    onReachUs: {
                        if MFMailComposeViewController.canSendMail() {
                            showMailComposer = true
                        } else {
                            showMailUnavailable = true
                        }
                    }
                )

                FocusTitleView(title: AppConfig.appName)

                ScrollView {
                    VStack(spacing: 32) {

                        courseInformation(
                            availableWidth: geometry.size.width,
                            isWideLayout: isWideLayout
                        )

                        actionButtons(isWideLayout: isWideLayout)

                        if let message = appState.statusMessage(
                            for: course.courseID
                        ) {
                            Text(message)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(.horizontal, isWideLayout ? 40 : 20)
                    .padding(.top, 24)
                    .padding(.bottom, 40)
                    .frame(maxWidth: 1100)
                    .frame(maxWidth: .infinity)
                }
                .background(Color.clear)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.appBackground.ignoresSafeArea())
        }
        .navigationBarHidden(true)
        //Warning ovrelay for screen recording on
        .overlay {
            if showScreenRecordingAlert {
                screenRecordingAlert
            }
        }

        // Video player
        .fullScreenCover(isPresented: $showVideoPlayer) {
            VideoPlayerScreen(
                videoURL: appState.localVideoURL(for: course)
            )
        }
        
        .fullScreenCover(isPresented: $showPreviewVideo) {
            if let previewURL = previewVideoURL {
                VideoPlayerScreen(videoURL: previewURL)
            }
        }

        // HTML test screen
//        .fullScreenCover(isPresented: $showHTMLTest) {
//            HTMLTestScreen(
//                htmlURL: appState.localHTMLURL(for: course),
//                title: course.courseTitle
//            )
//        }
        
        .background {
            NavigationLink(
                destination: HTMLTestScreen(
                    htmlURL: appState.localHTMLURL(for: course),
                    title: course.courseTitle
                ),
                isActive: $showHTMLTest
            ) {
                EmptyView()
            }
            .hidden()
        }
        
        // Info screen
        .fullScreenCover(isPresented: $showInfo) {
            InfoScreen(appState: appState)
        }
        
        // Privacy Policy screen
        .fullScreenCover(isPresented: $showPrivacyPolicy) {
            PrivacyPolicyScreen(
                url: URL(string: "https://focusmedica.com/privacy.html")!
            )
        }
        
        // Mail composer screen
        .sheet(isPresented: $showMailComposer) {
            MailComposerView(
                ccRecipients: ["info@focusmedica.com"]
            )
        }
        
        //Alert when mail is not availble
        .alert("Mail Not Available", isPresented: $showMailUnavailable) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Please configure an email account in the Mail app to contact Focus Medica.")
        }
    }

    // MARK: - Course Information

    private func courseInformation(
        availableWidth: CGFloat,
        isWideLayout: Bool
    ) -> some View {

        let imageWidth: CGFloat = isWideLayout
            ? min(availableWidth * 0.30, 300)
            : min(max(availableWidth * 0.32, 110), 190)

        return HStack(alignment: .top, spacing: 20) {

            Image(imageAssetName)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(
                    width: imageWidth,
                    height: imageWidth * 1.3
                )
                .clipped()
                .clipShape(
                    RoundedRectangle(cornerRadius: 18)
                )

            VStack(alignment: .leading, spacing: 18) {

                Text(course.courseTitle)
                    .font(
                        .system(
                            size: isWideLayout ? 30 : 22,
                            weight: .bold
                        )
                    )
                    .foregroundColor(.black)
                    .fixedSize(horizontal: false, vertical: true)

                Text(course.courseDescription)
                    .font(
                        .system(size: isWideLayout ? 20 : 17)
                    )
                    .foregroundColor(Color(hex: 0x333333))
//                    .foregroundColor(.primary.opacity(0.8))
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Action Buttons

    
    @ViewBuilder
    private func actionButtons(isWideLayout: Bool) -> some View {

        if !isPurchased {

            if isWideLayout {
                VStack(spacing: 22) {
                    HStack(spacing: 24) {
                        previewVideoButton
                        buyContentButton
                    }

                    takeTestButton
                        .disabled(true)
                }
            } else {
                VStack(spacing: 22) {
                    previewVideoButton
                    buyContentButton

                    takeTestButton
                        .disabled(true)
                }
            }

        } else {

            Group {
                if isWideLayout {
                    HStack(spacing: 24) {
                        videoButton
                        takeTestButton
                    }
                } else {
                    VStack(spacing: 22) {
                        videoButton
                        takeTestButton
                    }
                }
            }
        }
    }


    
    // MARK: - Preview Video Button

    private var previewVideoButton: some View {

        Button {
            guard previewVideoURL != nil else {
                return
            }

            if UIScreen.main.isCaptured {
                showScreenRecordingAlert = true
            } else {
                showPreviewVideo = true
            }
        } label: {

            Label(AppConfig.btnPreviewVideo, systemImage: "play.circle.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
                .frame(minWidth: 230, minHeight: 62)
                .background(Color.appTeal)
                .clipShape(Capsule())
                .shadow(
                    color: .black.opacity(0.15),
                    radius: 5,
                    x: 0,
                    y: 3
                )
        }
        .buttonStyle(.plain)
        .disabled(previewVideoURL == nil)
    }
    
    // MARK: - Buy Content

    private var buyContentButton: some View {
        Button {
            Task {
                await appState.buyContent(course)
            }
        } label: {
            Label {
                Text(isDownloadingHTML ? "\(AppConfig.downloadingMessage)..." : AppConfig.btnBuy)
            } icon: {
                if isDownloadingHTML {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "cart.fill")
                }
            }
            .font(.system(size: 18, weight: .bold))
            .foregroundColor(.white)
            .frame(minWidth: 220, minHeight: 62)
            .background(Color.appTeal)
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.15), radius: 5, x: 0, y: 3)
        }
        .buttonStyle(.plain)
        .disabled(isDownloadingHTML)
    }
    
    // MARK: - Preview Video Button
    
//    private var previewVideoURL: URL? {
//        guard let videoID = Int(course.courseVideoID),
//              (1...6).contains(videoID) else {
//            return nil
//        }
//
//        let fileName = "course_preview_\(videoID).mp4"
//
//        guard let resourceURL = Bundle.main.resourceURL else {
//            print("❌ Bundle resource URL unavailable")
//            return nil
//        }
//
//        print("📁 Bundle path:", resourceURL.path)
//
//        // List all MP4 files, including nested folders
//        if let enumerator = FileManager.default.enumerator(
//            at: resourceURL,
//            includingPropertiesForKeys: nil
//        ) {
//            for case let fileURL as URL in enumerator {
//                if fileURL.pathExtension.lowercased() == "mp4" {
//                    print("🎬 Bundled video:", fileURL.path)
//                }
//            }
//        }
//
//        let fileManager = FileManager.default
//
//        // Search for the exact filename recursively
//        if let enumerator = fileManager.enumerator(
//            at: resourceURL,
//            includingPropertiesForKeys: nil
//        ) {
//            for case let fileURL as URL in enumerator {
//                if fileURL.lastPathComponent == fileName {
//                    print("✅ Preview video found:", fileURL)
//                    return fileURL
//                }
//            }
//        }
//
//        print("❌ Preview video NOT found:", fileName)
//        return nil
//    }

    private var previewVideoURL: URL? {
        guard let videoID = Int(course.courseVideoID) else {
            return nil
        }

        return Bundle.main.url(
            forResource: "course_preview_\(videoID)",
            withExtension: "mp4"
        )
    }

    // MARK: - Video Button

    private var videoButton: some View {
        Button {
            if isVideoDownloaded {
                    if UIScreen.main.isCaptured {
                        showScreenRecordingAlert = true
                    } else {
                        showVideoPlayer = true
                    }
                } else {
                    Task {
                        await appState.downloadVideo(course)
                    }
                }
        } label: {
            HStack(spacing: 10) {

                if isDownloadingVideo {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(
                        systemName: isVideoDownloaded
                            ? "play.fill"
                            : "arrow.down.circle.fill"
                    )
                }

                Text(
                    isDownloadingVideo
                        ? "\(AppConfig.downloadingMessage)..."
                        : isVideoDownloaded
                    ? AppConfig.btnPlayVideo
                    : AppConfig.btnDownloadVideo // "Download video"
                )
            }
            .font(.system(size: 18, weight: .bold))
            .foregroundColor(.white)
            .frame(minWidth: 220, minHeight: 62)
            .background(Color.appTeal)
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.15), radius: 5, x: 0, y: 3)
        }
        .buttonStyle(.plain)
        .disabled(isDownloadingVideo)
    }

    // MARK: - Test Button

    private var takeTestButton: some View {
        Button {
            if isHTMLDownloaded {
                showHTMLTest = true
            } else {
                Task {
                    let isAvailable = await appState.downloadHTML(course)

                    if isAvailable {
                        showHTMLTest = true
                    }
                }
            }
        } label: {
            HStack(spacing: 10) {

                if isDownloadingHTML {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(
                        systemName: isHTMLDownloaded
                            ? "questionmark.square.fill"
                            : "arrow.down.circle.fill"
                    )
                }

                Text(
                    isDownloadingHTML
                    ? "\(AppConfig.downloadingMessage) \(AppConfig.btnTakeTest)..." : AppConfig.btnTakeTest //"Take a test"
//                        : isHTMLDownloaded
//                            ? "Take a test"
//                            : "Download quiz"
                )
            }
            .font(.system(size: 18, weight: .bold))
            .foregroundColor(.white)
            .frame(minWidth: 220, minHeight: 62)
            .background(
                isPurchased ? Color.appTeal : Color.gray
            )
            .opacity(isPurchased ? 1.0 : 0.65)
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.15), radius: 5, x: 0, y: 3)
        }
        .buttonStyle(.plain)
        .disabled(isDownloadingHTML)
    }

}
