//
//  SchoolView.swift
//  Kiosuo
//
//  Status sheet, login screen and the small diary card used on Home.
//

import SwiftUI

// MARK: - Shared wording

extension SchoolSessionStore {
    var statusTitle: String {
        if hasSession && !isPingEnabled { return "дневник подключён" }
        switch status {
        case .signedOut: return "дневник не подключён"
        case .checking: return "проверяю связь"
        case .online: return "дневник на связи"
        case .offline: return "нет связи с дневником"
        case .expired: return "сессия истекла"
        }
    }

    var statusHint: String {
        if hasSession && !isPingEnabled { return "пинг выключен — включи его ниже" }
        switch status {
        case .signedOut:
            return "войди через Госуслуги — как на сайте школы"
        case .checking:
            return "первый запрос к diaryapi.kiasuo.ru"
        case .online:
            if !profileName.isEmpty && !profileSchool.isEmpty {
                return "\(profileName) · \(profileSchool)"
            }
            if !profileName.isEmpty {
                return "\(profileName) · пинг каждые 60 секунд"
            }
            return "пинг каждые 60 секунд"
        case .offline:
            return lastError ?? "проверь интернет"
        case .expired:
            return "токен больше не действует — войди заново"
        }
    }

    var lastPingLabel: String {
        guard let lastPing else { return "ещё не пинговали" }
        return "последний пинг в \(Fmt.time.string(from: lastPing))"
    }

    var shortStatus: String {
        if hasSession && !isPingEnabled { return "на паузе" }
        switch status {
        case .signedOut: return "не подключён"
        case .checking: return "проверяю…"
        case .online: return "на связи"
        case .offline: return "нет связи"
        case .expired: return "нужен вход"
        }
    }
}

// MARK: - Status sheet

struct SchoolView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var school: SchoolSessionStore

    @State private var showLogin = false
    @State private var showLogout = false

    var body: some View {
        let p = theme.palette(for: scheme)

        NavigationStack {
            ZStack {
                M3Backdrop()

                ScrollView {
                    VStack(spacing: 16) {
                        statusCard(p)

                        if school.hasSession {
                            sessionCard(p)
                            pingCard(p)
                            signOutButton(p)
                        } else {
                            loginCard(p)
                        }

                        privacyCard(p)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("Дневник")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(theme.isPlain ? Color.accentColor : p.primary)
                }
            }
            .toolbarBackground(p.surface.opacity(0.95), for: .navigationBar)
        }
        .sheet(isPresented: $showLogin) {
            SchoolLoginView()
                .environmentObject(theme)
                .environmentObject(school)
        }
        .alert("Выйти из дневника?", isPresented: $showLogout) {
            Button("Выйти", role: .destructive) {
                school.signOut()
                Haptics.warning()
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Токен сессии удалится из Keychain, а вход в pwa.kiasuo.ru забудется. Локальные оценки и задачи Kiosuo останутся на месте.")
        }
    }

    // MARK: Status

    private func statusCard(_ p: M3Palette) -> some View {
        M3Card(padding: 18, tone: .primary) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: statusIcon)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(p.onPrimaryContainer)
                        .frame(width: 50, height: 50)
                        .background(p.onPrimaryContainer.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 16, style: .continuous))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(school.statusTitle)
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(p.onPrimaryContainer)
                        Text(school.statusHint)
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(p.onPrimaryContainer.opacity(0.72))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 4)

                    if school.isPinging {
                        ProgressView()
                            .tint(p.onPrimaryContainer)
                    } else {
                        Circle()
                            .fill(statusTint(p))
                            .frame(width: 10, height: 10)
                    }
                }

                Rectangle()
                    .fill(p.onPrimaryContainer.opacity(0.12))
                    .frame(height: 1)

                HStack(spacing: 10) {
                    Label(school.lastPingLabel, systemImage: "clock.arrow.circlepath")
                        .font(.system(.caption2, design: .rounded).weight(.semibold))
                        .foregroundStyle(p.onPrimaryContainer.opacity(0.7))
                    Spacer()
                    Text("pwa.kiasuo.ru")
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(p.onPrimaryContainer.opacity(0.55))
                }
            }
        }
    }

    private var statusIcon: String {
        switch school.status {
        case .signedOut: return "building.columns.fill"
        case .checking: return "arrow.triangle.2.circlepath"
        case .online: return "checkmark.seal.fill"
        case .offline: return "wifi.slash"
        case .expired: return "key.slash.fill"
        }
    }

    private func statusTint(_ p: M3Palette) -> Color {
        switch school.status {
        case .online: return Color(hex: p.isDark ? "#8BE6B0" : "#1D7A4C")
        case .offline, .expired: return p.error
        case .checking: return p.primary
        case .signedOut: return p.onPrimaryContainer.opacity(0.45)
        }
    }

    // MARK: Login

    private func loginCard(_ p: M3Palette) -> some View {
        M3Card(padding: 18) {
            VStack(alignment: .leading, spacing: 12) {
                Label("вход через Госуслуги", systemImage: "person.badge.key.fill")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)

                Text("Откроется настоящий pwa.kiasuo.ru. Войди так же, как в браузере: ESIA попросит логин и код из SMS. Kiosuo не видит пароль и не хранит его — только токен готовой сессии в Keychain.")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)

                M3Button("Войти в дневник", icon: "arrow.up.right") {
                    showLogin = true
                }

                if school.status == .expired, let error = school.lastError {
                    Text(error)
                        .font(.system(.caption2, design: .rounded).weight(.semibold))
                        .foregroundStyle(p.error)
                }
            }
        }
    }

    // MARK: Session

    private func sessionCard(_ p: M3Palette) -> some View {
        M3Card(padding: 18) {
            VStack(alignment: .leading, spacing: 12) {
                Label("сессия", systemImage: "person.crop.circle.fill")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)

                infoRow("аккаунт", school.profileName.isEmpty ? "Госуслуги" : school.profileName, p)
                if !school.profileSchool.isEmpty {
                    infoRow("школа", school.profileSchool, p)
                }
                infoRow("адрес", "pwa.kiasuo.ru", p, monospaced: true)

                M3Button("Открыть дневник", icon: "safari.fill", kind: .tonal) {
                    showLogin = true
                }
            }
        }
    }

    private func infoRow(_ title: String, _ value: String, _ p: M3Palette, monospaced: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(p.onSurfaceVariant)
            Spacer(minLength: 12)
            Text(value)
                .font(.system(.caption, design: monospaced ? .monospaced : .rounded).weight(.semibold))
                .foregroundStyle(p.onSurface)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
        }
    }

    // MARK: Ping

    private func pingCard(_ p: M3Palette) -> some View {
        M3Card(padding: 18) {
            VStack(alignment: .leading, spacing: 12) {
                Toggle(isOn: $school.isPingEnabled) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("пинговать дневник")
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(p.onSurface)
                        Text("GET /diary/me каждые 60 секунд, пока Kiosuo открыт.")
                            .font(.system(.caption2, design: .rounded))
                            .foregroundStyle(p.onSurfaceVariant)
                    }
                }
                .tint(theme.isPlain ? .accentColor : p.primary)

                HStack(spacing: 8) {
                    M3Button("Проверить сейчас", icon: "arrow.clockwise", kind: .tonal) {
                        school.pingNow()
                    }
                    .disabled(school.isPinging)
                    .opacity(school.isPinging ? 0.55 : 1)

                    M3Button("Открыть", icon: "safari.fill", kind: .outline) {
                        showLogin = true
                    }
                }

                Text("это не школьный дневник внутри Kiosuo и не синхронизация оценок. приложение просто поддерживает твою сессию на pwa.kiasuo.ru активной.")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func signOutButton(_ p: M3Palette) -> some View {
        Button {
            showLogout = true
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                Text("выйти из дневника")
            }
            .font(.system(.subheadline, design: .rounded).weight(.semibold))
            .foregroundStyle(p.error)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(p.errorContainer.opacity(0.55))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: Privacy

    private func privacyCard(_ p: M3Palette) -> some View {
        M3Card(padding: 18) {
            VStack(alignment: .leading, spacing: 10) {
                Label("как это работает", systemImage: "lock.shield.fill")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)

                bullet("Kiosuo открывает pwa.kiasuo.ru в WKWebView и даёт войти через ESIA.", p)
                bullet("после входа токены сохраняются в Keychain этого iPhone.", p)
                bullet("раз в минуту уходит авторизованный GET /diary/me — это и есть пинг.", p)
                bullet("в фоне iOS не гарантирует сеть каждую минуту, поэтому пинг работает, пока приложение открыто.", p)
                bullet("оценки и задачи Kiosuo по-прежнему живут только локально.", p)
            }
        }
    }

    private func bullet(_ text: String, _ p: M3Palette) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle()
                .fill(p.primary)
                .frame(width: 5, height: 5)
                .padding(.top, 5)
            Text(text)
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(p.onSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Login screen

struct SchoolLoginView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var school: SchoolSessionStore

    @State private var isLoading = true
    @State private var progress = 0.0
    @State private var loadError: String?
    @State private var reloadSignal = 0

    var body: some View {
        let p = theme.palette(for: scheme)

        NavigationStack {
            ZStack(alignment: .top) {
                SchoolWebView(
                    store: school,
                    isLoading: $isLoading,
                    progress: $progress,
                    loadError: $loadError,
                    reloadSignal: reloadSignal
                )
                .ignoresSafeArea(edges: .bottom)

                if isLoading {
                    ProgressView(value: progress)
                        .progressViewStyle(.linear)
                        .tint(theme.isPlain ? .accentColor : p.primary)
                        .scaleEffect(x: 1, y: 0.6, anchor: .top)
                }

                if let loadError {
                    errorOverlay(loadError, p)
                }
            }
            .navigationTitle("Вход в дневник")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { dismiss() }
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(theme.isPlain ? Color.accentColor : p.primary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        loadError = nil
                        reloadSignal += 1
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .foregroundStyle(theme.isPlain ? Color.accentColor : p.primary)
                }
            }
            .toolbarBackground(p.surface.opacity(0.96), for: .navigationBar)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                hintBar(p)
            }
        }
        .onChange(of: school.loginSignal) { _, _ in
            Haptics.success()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                dismiss()
            }
        }
    }

    private func hintBar(_ p: M3Palette) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "lock.fill")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(theme.isPlain ? Color.accentColor : p.primary)

            Text(school.hasSession
                 ? "ты уже вошёл. здесь можно открыть дневник или сменить аккаунт."
                 : "войди через Госуслуги. пароль вводится на сайте Госуслуг и не попадает в Kiosuo.")
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(p.onSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(p.surfaceContainerHigh)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(p.outlineVariant.opacity(0.4))
                .frame(height: 0.5)
        }
    }

    private func errorOverlay(_ message: String, _ p: M3Palette) -> some View {
        VStack(spacing: 14) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(p.error)

            Text("не открылось")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(p.onSurface)

            Text(message)
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(p.onSurfaceVariant)
                .multilineTextAlignment(.center)

            M3Button("Повторить", icon: "arrow.clockwise") {
                loadError = nil
                reloadSignal += 1
            }
        }
        .padding(22)
        .frame(maxWidth: 300)
        .background(p.surfaceContainerHigh)
        .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 12 : 26, style: .continuous))
        .shadow(color: .black.opacity(0.16), radius: 24, y: 10)
        .padding(.horizontal, 28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(p.surface.opacity(0.55))
    }
}

// MARK: - Home card

struct SchoolStatusCard: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var school: SchoolSessionStore

    let action: () -> Void

    var body: some View {
        let p = theme.palette(for: scheme)

        Button {
            Haptics.selection()
            action()
        } label: {
            M3Card(padding: 14) {
                HStack(spacing: 12) {
                    Image(systemName: icon)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(tint(p))
                        .frame(width: 40, height: 40)
                        .background(tint(p).opacity(0.13))
                        .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 13, style: .continuous))

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text("школьный дневник")
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .foregroundStyle(p.onSurface)
                            Text(school.shortStatus)
                                .font(.system(size: 9, weight: .bold, design: .rounded))
                                .foregroundStyle(tint(p))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(tint(p).opacity(0.12))
                                .clipShape(Capsule())
                        }

                        Text(subtitle)
                            .font(.system(.caption2, design: .rounded))
                            .foregroundStyle(p.onSurfaceVariant)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)

                    if school.isPinging {
                        ProgressView()
                            .tint(tint(p))
                    } else {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(p.onSurfaceVariant.opacity(0.45))
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Школьный дневник: \(school.statusTitle)")
    }

    private var icon: String {
        switch school.status {
        case .signedOut: return "building.columns.fill"
        case .checking: return "arrow.triangle.2.circlepath"
        case .online: return "checkmark.seal.fill"
        case .offline: return "wifi.slash"
        case .expired: return "key.slash.fill"
        }
    }

    private var subtitle: String {
        switch school.status {
        case .signedOut:
            return "войти через Госуслуги на pwa.kiasuo.ru"
        case .checking:
            return "проверяю токен…"
        case .online:
            return "\(school.lastPingLabel) · пинг каждые 60 сек"
        case .offline:
            return "\(school.lastError ?? "нет связи") · \(school.lastPingLabel)"
        case .expired:
            return "войди заново, чтобы продолжить пинг"
        }
    }

    private func tint(_ p: M3Palette) -> Color {
        switch school.status {
        case .online: return Color(hex: p.isDark ? "#8BE6B0" : "#1D7A4C")
        case .offline, .expired: return p.error
        case .checking: return p.primary
        case .signedOut: return p.tertiary
        }
    }
}
