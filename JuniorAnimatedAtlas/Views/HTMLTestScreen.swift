//
//  HTMLTestScreen.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 01/12/26.
//


import SwiftUI
import WebKit

struct HTMLTestScreen: View {
    let htmlURL: URL
    let title: String

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {

            // Shared application header
            FocusHeaderView(
                showsBackButton: true,
                showsMenu: false,
                onBack: {
                    dismiss()
                }
            )

            // Quiz title
//            FocusTitleView(title: "Quiz - \(title)")
            FocusTitleView(title: "\(title)")

            // HTML quiz content
            LocalHTMLWebView(htmlURL: htmlURL)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.appBackground)
        }
        .background(Color.appBackground.ignoresSafeArea())
        .navigationBarHidden(true)
//        .toolbar(.hidden, for: .navigationBar)
        
    }
}

// MARK: - HTML Web View

private struct LocalHTMLWebView: UIViewRepresentable {
    let htmlURL: URL

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()

        let webView = WKWebView(
            frame: .zero,
            configuration: configuration
        )

        webView.backgroundColor = UIColor(Color.appBackground)
        webView.isOpaque = false

        // Allow vertical scrolling only
        webView.scrollView.isScrollEnabled = true
        webView.scrollView.alwaysBounceVertical = true
        webView.scrollView.alwaysBounceHorizontal = false
        webView.scrollView.showsHorizontalScrollIndicator = false
        webView.scrollView.showsVerticalScrollIndicator = true
        webView.scrollView.bounces = true

        // Disable zooming
        webView.scrollView.pinchGestureRecognizer?.isEnabled = false

        // Prevent double-tap zoom
        webView.scrollView.panGestureRecognizer.isEnabled = true

        webView.scrollView.contentInsetAdjustmentBehavior = .never

        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        guard FileManager.default.fileExists(atPath: htmlURL.path) else {
            return
        }

        webView.loadFileURL(
            htmlURL,
            allowingReadAccessTo: htmlURL.deletingLastPathComponent()
        )
        
        webView.scrollView.minimumZoomScale = 1.0
        webView.scrollView.maximumZoomScale = 1.0
    }
}
