//
//  MainTabView.swift
//  Kiosuo
//

import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case home
    case ai
    case grades
    case tasks
    case more

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Главная"
        case .ai: return "AI"
        case .grades: return "Оценки"
        case .tasks: return "Дела"
        case .more: return "Ещё"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .ai: return "sparkles"
        case .grades: return "chart.bar"
        case .tasks: return "checklist"
        case .more: return "ellipsis.circle"
        }
    }

    var selectedIcon: String {
        switch self {
        case .home: return "house.fill"
        case .ai: return "sparkles"
        case .grades: return "chart.bar.fill"
        case .tasks: return "checklist"
        case .more: return "ellipsis.circle.fill"
        }
    }
}

struct MainTabView: View {
    @State private var tab: AppTab = .home

    init() {
        #if DEBUG
        if let requested = SmokeSupport.requestedTab {
            _tab = State(initialValue: requested)
        }
        #endif
    }

    var body: some View {
        Group {
            switch tab {
            case .home:
                HomeView(selectedTab: $tab)
            case .ai:
                AITutorView()
            case .grades:
                GradesView()
            case .tasks:
                TasksView()
            case .more:
                MoreView()
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            M3TabBar(selection: $tab)
        }
    }
}

struct M3TabBar: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme

    @Binding var selection: AppTab

    var body: some View {
        let p = theme.palette(for: scheme)

        HStack(spacing: 2) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    Haptics.selection()
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                        selection = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: selection == tab ? tab.selectedIcon : tab.icon)
                            .font(.system(size: 18, weight: .semibold))
                            .frame(height: 21)
                        Text(tab.title)
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background {
                        if selection == tab {
                            Capsule()
                                .fill(p.secondaryContainer)
                        }
                    }
                    .foregroundStyle(selection == tab ? p.onSecondaryContainer : p.onSurfaceVariant)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background {
            RoundedRectangle(cornerRadius: theme.isPlain ? 0 : 30, style: .continuous)
                .fill(p.surfaceContainerHigh)
                .shadow(color: .black.opacity(theme.isPlain ? 0.06 : 0.14), radius: 20, y: 8)
        }
        .overlay {
            if !theme.isPlain {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(p.outlineVariant.opacity(0.35), lineWidth: 1)
            }
        }
        .padding(.horizontal, theme.isPlain ? 0 : 16)
        .padding(.top, 8)
        .padding(.bottom, theme.isPlain ? 0 : 6)
    }
}
