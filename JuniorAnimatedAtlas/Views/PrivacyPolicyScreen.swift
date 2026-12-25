//
//  PrivacyPolicyScreen.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 02/12/26.
//



import SwiftUI
import WebKit

struct PrivacyPolicyScreen: View {
    let url: URL

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            PrivacyPolicyWebView(url: url)
                .ignoresSafeArea()

            CloseButton {
                dismiss()
            }
            .padding(.top, 12)
            .padding(.trailing, 16)
        }
        .background(Color.white)
    }
}

private struct PrivacyPolicyWebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.backgroundColor = .white
        webView.isOpaque = false
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        // The URL is loaded when the web view is created.
    }
}
