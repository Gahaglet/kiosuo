//
//  SettingsView.swift
//  Kiosuo
//

import SwiftUI
import SwiftData
import UserNotifications
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var school: SchoolSessionStore
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @AppStorage("kiosuo.hasOnboarded") private var hasOnboarded = true
    @AppStorage("kiosuo.demoMode") private var demoMode = true
    @AppStorage("kiosuo.aiModel") private var aiModel = "gpt-4o-mini"

    @State private var showAISettings = false
    @State private var showSchool = false
    @State private var showResetDemo = false
    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined
    @State private var keyPresent = KeychainStore.hasKey

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"
    }

    var body: some View {
        let p = theme.palette(for: scheme)

        NavigationStack {
            ZStack {
                M3Backdrop()

                ScrollView {
                    VStack(spacing: 16) {
                        appearanceCard(p)
                        accentCard(p)
                        styleCard(p)
                        schoolCard(p)
                        aiCard(p)
                        notificationsCard(p)
                        dataCard(p)
                        aboutCard(p)
                        footer(p)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("Настройки")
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
        .sheet(isPresented: $showAISettings) {
            AISettingsView()
                .environmentObject(theme)
        }
        .sheet(isPresented: $showSchool) {
            SchoolView()
                .environmentObject(theme)
                .environmentObject(school)
        }
        .onAppear {
            keyPresent = KeychainStore.hasKey
            refreshNotificationStatus()
        }
        .onChange(of: showAISettings) { _, shown in
            if !shown {
                keyPresent = KeychainStore.hasKey
            }
        }
        .alert("Сбросить к демо-данным?", isPresented: $showResetDemo) {
            Button("Сбросить", role: .destructive) {
                NotificationService.cancelAllTasks()
                SampleData.wipe(context)
                SampleData.seed(context)
                Haptics.warning()
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Оценки, задачи, карточки и чаты заменятся демо-набором. Ключ OpenAI и имя останутся.")
        }
    }

    // MARK: - Appearance

    private func appearanceCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Label("оформление", systemImage: "circle.lefthalf.filled")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)

                Picker("Тема", selection: $theme.appearance) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .tint(theme.isPlain ? .accentColor : p.primary)

                Text("система подстраивается под светлую или тёмную тему iPhone. можно зафиксировать вручную.")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func accentCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("акцент", systemImage: "paintpalette.fill")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onSurface)
                    Spacer()
                    Text(theme.isPlain ? "системный" : "seed-цвет")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(p.onSurfaceVariant)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(p.surfaceContainerHigh)
                        .clipShape(Capsule())
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 42), spacing: 10)], spacing: 10) {
                    ForEach(ThemeManager.accents) { option in
                        Button {
                            theme.setAccent(option.hex)
                        } label: {
                            Circle()
                                .fill(Color(hex: option.hex))
                                .frame(width: 38, height: 38)
                                .overlay {
                                    if theme.seedHex == option.hex {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 13, weight: .black))
                                            .foregroundStyle(.white)
                                    }
                                }
                                .overlay {
                                    Circle()
                                        .stroke(p.onSurface.opacity(theme.seedHex == option.hex ? 0.3 : 0), lineWidth: 2)
                                        .padding(-3)
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }

                ColorPicker(
                    "свой цвет",
                    selection: customColorBinding,
                    supportsOpacity: false
                )
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(p.onSurfaceVariant)
                .tint(theme.isPlain ? .accentColor : p.primary)

                Text(theme.isPlain ? "в режиме без стиля используется системный accent color. seed-цвет вернётся вместе со стилем." : "из одного seed-цвета Kiosuo собирает всю палитру Material You 3.")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var customColorBinding: Binding<Color> {
        Binding(
            get: { Color(hex: theme.seedHex) },
            set: { newValue in
                let ui = UIColor(newValue)
                var r: CGFloat = 0
                var g: CGFloat = 0
                var b: CGFloat = 0
                var a: CGFloat = 0
                guard ui.getRed(&r, green: &g, blue: &b, alpha: &a) else { return }
                let hex = String(
                    format: "#%02X%02X%02X",
                    Int((r * 255).rounded()),
                    Int((g * 255).rounded()),
                    Int((b * 255).rounded())
                )
                theme.seedHex = hex
            }
        )
    }

    // MARK: - Style

    private func styleCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: theme.isPlain ? "paintbrush.slash.fill" : "paintbrush.pointed.fill")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(p.onPrimaryContainer)
                        .frame(width: 42, height: 42)
                        .background(p.primaryContainer)
                        .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 13, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Material You 3")
                            .font(.system(.subheadline, design: .rounded).weight(.bold))
                            .foregroundStyle(p.onSurface)
                        Text(theme.isPlain ? "стиль снят — системная вёрстка" : "динамические цвета и мягкие формы")
                            .font(.system(.caption2, design: .rounded))
                            .foregroundStyle(p.onSurfaceVariant)
                    }

                    Spacer()

                    Toggle("", isOn: Binding(
                        get: { !theme.isPlain },
                        set: { _ in theme.toggleStyle() }
                    ))
                    .labelsHidden()
                    .tint(theme.isPlain ? .accentColor : p.primary)
                }

                Text("одна кнопка убирает кастомные цвета, скругления и фоновые пятна. вернуть можно так же.")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)

                M3Button(
                    theme.isPlain ? "Вернуть Material You 3" : "Снять стиль",
                    icon: theme.isPlain ? "wand.and.stars" : "paintbrush.slash",
                    kind: .outline
                ) {
                    theme.toggleStyle()
                }
            }
        }
    }

    // MARK: - School diary

    private func schoolCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("школьный дневник", systemImage: "building.columns.fill")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onSurface)
                    Spacer()
                    Text(school.shortStatus)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(school.hasSession ? p.primary : p.onSurfaceVariant)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(school.hasSession ? p.primaryContainer : p.surfaceContainerHigh)
                        .clipShape(Capsule())
                }

                Text(school.hasSession
                     ? "\(school.lastPingLabel). авторизованный GET /diary/me уходит раз в минуту, пока Kiosuo открыт."
                     : "войди через Госуслуги на pwa.kiasuo.ru. Kiosuo сохранит только токен сессии в Keychain.")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)

                if school.hasSession {
                    Toggle(isOn: $school.isPingEnabled) {
                        Text("пинговать каждые 60 секунд")
                            .font(.system(.caption, design: .rounded).weight(.semibold))
                            .foregroundStyle(p.onSurface)
                    }
                    .tint(theme.isPlain ? .accentColor : p.primary)
                }

                M3Button(school.hasSession ? "Открыть дневник" : "Войти в дневник", icon: "arrow.up.right", kind: .tonal) {
                    showSchool = true
                }

                Text("в фоне iOS не гарантирует сеть каждую минуту — пинг работает, пока приложение открыто.")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - AI

    private func aiCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("AI-помощник", systemImage: "sparkles")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onSurface)
                    Spacer()
                    Text(keyPresent ? "ключ есть" : "демо")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(keyPresent ? p.primary : p.onSurfaceVariant)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(keyPresent ? p.primaryContainer : p.surfaceContainerHigh)
                        .clipShape(Capsule())
                }

                Text("\(aiModel) · \(demoMode ? "демо-режим включён" : "живые ответы")")
                    .font(.system(.caption, design: .rounded).weight(.semibold))
                    .foregroundStyle(p.onSurfaceVariant)

                Text(keyPresent ? "ключ OpenAI хранится в Keychain. его можно заменить или удалить в любой момент." : "без ключа AI отвечает локально. ключ можно добавить в настройках AI.")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)

                M3Button("Настроить AI", icon: "gearshape.fill", kind: .tonal) {
                    showAISettings = true
                }
            }
        }
    }

    // MARK: - Notifications

    private func notificationsCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("уведомления", systemImage: "bell.badge.fill")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onSurface)
                    Spacer()
                    Text(notificationTitle)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(notificationColor(p))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(notificationColor(p).opacity(0.13))
                        .clipShape(Capsule())
                }

                Text("напомню о дедлайнах задач и конце фокус-сессии. без спама и рекламы.")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)

                switch notificationStatus {
                case .notDetermined:
                    M3Button("Разрешить", icon: "bell.fill", kind: .tonal) {
                        requestNotifications()
                    }
                case .denied:
                    M3Button("Открыть настройки iOS", icon: "gear", kind: .outline) {
                        openSystemSettings()
                    }
                case .authorized, .provisional, .ephemeral:
                    Text("уведомления разрешены. задачи и фокус будут напоминать о себе.")
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(p.onSurfaceVariant)
                @unknown default:
                    EmptyView()
                }
            }
        }
    }

    private var notificationTitle: String {
        switch notificationStatus {
        case .authorized, .provisional, .ephemeral: return "включены"
        case .denied: return "выключены"
        case .notDetermined: return "не спрашивали"
        @unknown default: return "неизвестно"
        }
    }

    private func notificationColor(_ p: M3Palette) -> Color {
        switch notificationStatus {
        case .authorized, .provisional, .ephemeral: return p.primary
        case .denied: return p.error
        case .notDetermined: return p.onSurfaceVariant
        @unknown default: return p.onSurfaceVariant
        }
    }

    private func refreshNotificationStatus() {
        Task { @MainActor in
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            notificationStatus = settings.authorizationStatus
        }
    }

    private func requestNotifications() {
        Task { @MainActor in
            let granted = await NotificationService.requestPermission()
            if granted {
                notificationStatus = .authorized
                Haptics.success()
            } else {
                refreshNotificationStatus()
                Haptics.warning()
            }
        }
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }

    // MARK: - Data

    private func dataCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Label("данные", systemImage: "externaldrive.fill")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)

                Text("журнал, задачи, карточки и чаты лежат в локальной базе на этом iPhone. экспорт JSON — на вкладке «Ещё».")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Button {
                        showResetDemo = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.counterclockwise")
                            Text("демо-данные")
                        }
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(p.onSecondaryContainer)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 10)
                        .background(p.secondaryContainer)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        replayOnboarding()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.uturn.backward")
                            Text("онбординг")
                        }
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(p.onSurfaceVariant)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 10)
                        .background(p.surfaceContainerHigh)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 0)
                }
            }
        }
    }

    private func replayOnboarding() {
        Haptics.impact(.light)
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            hasOnboarded = false
        }
    }

    // MARK: - About

    private func aboutCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            HStack(spacing: 12) {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 14, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Kiosuo")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onSurface)
                    Text("версия \(version) · MIT")
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(p.onSurfaceVariant)
                }

                Spacer()

                Link(destination: URL(string: "https://github.com/Gahaglet/kiosuo")!) {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(p.primary)
                        .frame(width: 34, height: 34)
                        .background(p.surfaceContainerHigh)
                        .clipShape(Circle())
                }
            }
        }
    }

    private func footer(_ p: M3Palette) -> some View {
        VStack(spacing: 3) {
            Text("Kiosuo")
                .font(.system(size: 10, weight: .black, design: .rounded))
                .tracking(2)
                .foregroundStyle(p.onSurfaceVariant.opacity(0.55))
            Text("сделано с любовью для тех, кто учится.")
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(p.onSurfaceVariant.opacity(0.5))
        }
        .padding(.top, 4)
    }
}
