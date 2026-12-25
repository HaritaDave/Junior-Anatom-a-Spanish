//
//  MailComposerView.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 02/12/26.
//



import SwiftUI
import MessageUI

struct MailComposerView: UIViewControllerRepresentable {
    let ccRecipients: [String]

    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let composer = MFMailComposeViewController()
        composer.setToRecipients(ccRecipients)
        composer.mailComposeDelegate = context.coordinator
        composer.setSubject("Junior Animated Atlas - Enquiry")
        return composer
    }

    func updateUIViewController(
        _ controller: MFMailComposeViewController,
        context: Context
    ) { }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let parent: MailComposerView

        init(_ parent: MailComposerView) {
            self.parent = parent
        }

        func mailComposeController(
            _ controller: MFMailComposeViewController,
            didFinishWith result: MFMailComposeResult,
            error: Error?
        ) {
            parent.dismiss()
        }
    }
}
