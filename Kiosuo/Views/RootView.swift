//
//  RootView.swift
//  Kiosuo
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject private var theme: ThemeManager
    @AppStorage("kiosuo.hasOnboarded") private var hasOnboarded = false

    var body: some View {
        ZStack {
            if hasOnboarded {
                MainTabView()
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            } else {
                OnboardingView()
                    .transition(.opacity)
            }

            VStack {
                Spacer()
                if let toast = theme.toast {
                    StyleToast(message: toast)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .padding(.bottom, hasOnboarded ? 92 : 24)
                }
            }
            .allowsHitTesting(theme.toast != nil)
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: hasOnboarded)
        .animation(.spring(response: 0.35, dampingFraction: 0.86), value: theme.toast)
    }
}
