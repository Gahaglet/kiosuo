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
                        if selection == tab && !theme.isPlain {
                            Capsule()
                                .fill(p.secondaryContainer)
                        }
                    }
                    .foregroundStyle(
                        theme.isPlain
                            ? (selection == tab ? Color.accentColor : p.onSurfaceVariant)
                            : (selection == tab ? p.onSecondaryContainer : p.onSurfaceVariant)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(theme.isPlain ? 0 : 6)
        .background {
            if theme.isPlain {
                Rectangle()
                    .fill(p.surface)
                    .overlay(alignment: .top) {
                        Rectangle()
                            .fill(p.outlineVariant.opacity(0.5))
                            .frame(height: 0.5)
                    }
                    .ignoresSafeArea(edges: .bottom)
            } else {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(p.surfaceContainerHigh)
                    .shadow(color: .black.opacity(0.14), radius: 20, y: 8)
            }
        }
        .overlay {
            if !theme.isPlain {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(p.outlineVariant.opacity(0.35), lineWidth: 1)
            }
        }
        .padding(.horizontal, theme.isPlain ? 0 : 16)
        .padding(.top, theme.isPlain ? 0 : 8)
        .padding(.bottom, theme.isPlain ? 0 : 6)
    }
}
