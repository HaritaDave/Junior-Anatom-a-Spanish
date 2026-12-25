//
//  FocusHeaderView.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 30/11/26.
//



import SwiftUI

struct FocusHeaderView: View {

    // MARK: - Header Configuration

    var showsBackButton: Bool = false
    var showsMenu: Bool = true
    var onBack: (() -> Void)? = nil

    var onBuyAll: (() -> Void)? = nil
    var isBuyingAll: Bool = false
    var showsBuyAll: Bool = true

    var onInfo: (() -> Void)? = nil
    var onPrivacyPolicy: (() -> Void)? = nil
    var onReachUs: (() -> Void)? = nil

    // MARK: - Body

    
    var body: some View {
        HStack(spacing: 16) {

            // Back button, when required.
            if showsBackButton {
                Button {
                    onBack?()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 23, weight: .medium))
                        .foregroundColor(.black)
                        .frame(width: 44, height: 44)
                }
            }

            // Logo stays at the leading side of the header.
            FocusLogoView()

            Spacer(minLength: 8)

            // Right-side action.
            if showsBackButton {

                if showsMenu {
                    Menu {
                        Button {
                            onInfo?()
                        } label: {
                            Label("Info", systemImage: "info.circle")
                        }

                        Button {
                            onPrivacyPolicy?()
                        } label: {
                            Label("\(AppConfig.btnPrivacyPolicy)", systemImage: "hand.raised")
                        }

                        Button {
                            onReachUs?()
                        } label: {
                            Label(AppConfig.btnReachUs, systemImage: "envelope")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .rotationEffect(.degrees(90))
                            .font(.system(size: 23, weight: .bold))
//                            .foregroundColor(.black)
                            .foregroundColor(Color(hex: 0x191919))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    
                    /*
                     Image(systemName: "ellipsis")
                         .font(.system(size: 20, weight: .semibold))
                         .foregroundColor(Color(hex: 0x191919))
                         .frame(width: 44, height: 44)
                         .contentShape(Rectangle())
                     */
                }

            } else if showsBuyAll {
                Button {
                    onBuyAll?()
                } label: {
                    HStack(spacing: 8) {
                        Label {
                            Text(isBuyingAll ? "Processing..." : AppConfig.btnBuyAll)
                        } icon: {
                            if isBuyingAll {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "cart.fill")
                            }
                        }
                        .font(.system(
                            size: {
                                #if targetEnvironment(macCatalyst)
                                return 16
                                #else
                                return 13
                                #endif
                            }(),
                            weight: .bold
                        ))
                        .padding(.horizontal, {
                            #if targetEnvironment(macCatalyst)
                            return 20
                            #else
                            return 12
                            #endif
                        }())
                        .padding(.vertical, {
                            #if targetEnvironment(macCatalyst)
                            return 12
                            #else
                            return 7
                            #endif
                        }())
                        .foregroundColor(.white)
                        
//                        if isBuyingAll {
//                            ProgressView().tint(.white)
//                        }
//
////                        Text(isBuyingAll ? "Processing..." : "Buy All")
////                            .font(.system(size: 16, weight: .bold))
////                            .foregroundColor(.white)
//                        Text(isBuyingAll ? "Processing..." : "Buy All")
//                            .font(.system(
//                                size: {
//                                    #if targetEnvironment(macCatalyst)
//                                    return 16
//                                    #else
//                                    return 13
//                                    #endif
//                                }(),
//                                weight: .bold
//                            ))
//                            .padding(.horizontal, {
//                                #if targetEnvironment(macCatalyst)
//                                return 20
//                                #else
//                                return 12
//                                #endif
//                            }())
//                            .padding(.vertical, {
//                                #if targetEnvironment(macCatalyst)
//                                return 12
//                                #else
//                                return 7
//                                #endif
//                            }())
//                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
//                    .background(Color.appRed)
                    .background(Color.appBlue)
                    .clipShape(Capsule())
                }
                .disabled(isBuyingAll)
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.white)
    }

}
