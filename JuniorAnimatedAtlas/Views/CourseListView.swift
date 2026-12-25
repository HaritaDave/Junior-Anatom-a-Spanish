//
//  CourseListView.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 24/11/26.
//

import SwiftUI

struct CourseListView: View {
    @StateObject private var appState = AppState()

    var body: some View {
        NavigationView {
            Group {
                if appState.isLoading {
                    loadingView
                } else if let error = appState.errorMessage {
                    errorView(error)
                } else {
                    homeView
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .overlay(alignment: .bottom) {
            if !appState.activeDownloads.isEmpty {
                downloadBanner
                    .frame(maxWidth: 600)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                    .transition(
                        .move(edge: .bottom)
                        .combined(with: .opacity)
                    )
                    .zIndex(1)
            }
        }
        .animation(
            .easeInOut(duration: 0.25),
            value: appState.activeDownloads
        )
        .task {
            await appState.loadAppData()
        }
    }

    private var loadingView: some View {
        VStack(spacing: 14) {
            ProgressView()
            Text("Preparing your content…")
                .font(.headline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.appBackground)
    }
    
    private var downloadBanner: some View {
        VStack(alignment: .leading, spacing: 12) {

            Text("\(AppConfig.downloadingMessage)")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.white)

            ForEach(appState.activeDownloads) { download in

                HStack(spacing: 8) {

                    Text("\(AppConfig.downloadingMessage) \(download.title)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.95))
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    if let progress = download.progress {
                        Text("\(Int(progress * 100))%")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                            .monospacedDigit()
                    } else {
                        Text("Starting…")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white.opacity(0.8))
                    }

                    Button {
                        appState.cancelDownload(id: download.id)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.white.opacity(0.9))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Cancel download")
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color(hex: 0x164D63))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.2), radius: 8, y: 3)
        .opacity(0.70)
    }

    private func downloadProgressColor(_ progress: Double) -> Color {
        switch progress {
        case 0..<0.5:
            return .blue

        case 0.5..<0.9:
            return .orange

        default:
            return .green
        }
    }
    
    private func errorView(_ message: String) -> some View {
        VStack(spacing: 18) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 38))
                .foregroundColor(.orange)

            Text("Unable to load content")
                .font(.title3.bold())
                .foregroundColor(Color(hex: 0x191919))

            Text(message)
                .font(.body)
                .foregroundColor(Color(hex: 0x444444))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)

            Button {
                Task {
                    await appState.loadAppData()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.clockwise")
                    Text("Retry")
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 28)
                .padding(.vertical, 12)
                .background(Color.orange)
                .cornerRadius(8)
            }
            .buttonStyle(.plain)
        }
        .padding(32)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: 0xEAF5F7))
    }

    
    private var homeView: some View {
        GeometryReader { geometry in

            let courses = appState.downloadManifest?.courses ?? []

            let columnCount = columnCount(for: geometry.size.width)
            let horizontalPadding = horizontalPadding(for: geometry.size.width)
            let spacing: CGFloat = 14

            let availableWidth = geometry.size.width - (horizontalPadding * 2)

            let cardWidth = (
                availableWidth - (CGFloat(columnCount - 1) * spacing)
            ) / CGFloat(columnCount)

            let columns = Array(
                repeating: GridItem(.flexible(), spacing: spacing),
                count: columnCount
            )

            ZStack {
                Color.appBackground
                    .ignoresSafeArea()
//                Color.blue.ignoresSafeArea()

                VStack(spacing: 0) {
                    header
                    titleBar

                    ScrollView {
                        LazyVGrid(columns: columns, spacing: spacing) {
                            ForEach(courses) { course in
                                NavigationLink(
                                    destination: CourseDetailView(
                                        course: course,
                                        appState: appState
                                    )
                                ) {
                                    CourseCard(
                                        course: course,
                                        cardWidth: cardWidth
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, horizontalPadding)
                        .padding(.top, 16)
                        .padding(.bottom, 24)
                    }
                    .background(Color.clear)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.clear)
            }
        }
    }

    private var header: some View {
        FocusHeaderView(
            onBuyAll: {
                Task {
                    await appState.buyAllContent()
                }
            },
            isBuyingAll: appState.isBuyingAll,
//            showsBuyAll: !appState.areAllHTMLContentsDownloaded
            showsBuyAll: !appState.hasAnyCoursePurchased
        )
    }

    private var titleBar: some View {
        FocusTitleView(title: AppConfig.appName)
    }

    private func columnCount(for width: CGFloat) -> Int {
        if width < 600 {
            return 2
        } else if width < 950 {
            return 3
        } else {
            return 4
        }
    }

    private func horizontalPadding(for width: CGFloat) -> CGFloat {
        width < 600 ? 18 : 28
    }
}
