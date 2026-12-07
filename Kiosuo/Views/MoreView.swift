//
//  MoreView.swift
//  Kiosuo
//

import SwiftUI
import SwiftData

private enum MoreDestination: String, Identifiable {
    case flashcards
    case focus
    case school
    case achievements
    case settings
    case about

    var id: String { rawValue }
}

struct MoreView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var school: SchoolSessionStore
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelContext) private var context

    @AppStorage("kiosuo.userName") private var userName = "друг"

    @Query(sort: \Subject.createdAt) private var subjects: [Subject]
    @Query(sort: \Grade.date, order: .reverse) private var grades: [Grade]
    @Query(sort: \StudyTask.dueDate) private var tasks: [StudyTask]
    @Query(sort: \StudySession.date, order: .reverse) private var sessions: [StudySession]
    @Query(sort: \Flashcard.dueDate) private var cards: [Flashcard]

    @State private var destination: MoreDestination?
    @State private var showNameAlert = false
    @State private var nameDraft = ""
    @State private var showReset = false

    var body: some View {
        let p = theme.palette(for: scheme)

        ZStack {
            M3Backdrop()

            ScrollView {
                VStack(spacing: 16) {
                    profile(p)
                    stats(p)
                    styleCard(p)
                    menu(p)
                    dataCard(p)
                    footer(p)
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 26)
            }
            .scrollIndicators(.hidden)
        }
        .sheet(item: $destination) { item in
            switch item {
            case .flashcards:
                FlashcardsView().environmentObject(theme)
            case .focus:
                FocusView().environmentObject(theme)
            case .school:
                SchoolView()
                    .environmentObject(theme)
                    .environmentObject(school)
            case .achievements:
                AchievementsView().environmentObject(theme)
            case .settings:
                SettingsView()
                    .environmentObject(theme)
                    .environmentObject(school)
            case .about:
                AboutView().environmentObject(theme)
            }
        }
        .alert("Как тебя звать?", isPresented: $showNameAlert) {
            TextField("Имя", text: $nameDraft)
            Button("Сохранить") {
                let trimmed = nameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    userName = trimmed
                    Haptics.success()
                }
            }
            Button("Отмена", role: .cancel) {}
        }
        .alert("Сбросить данные?", isPresented: $showReset) {
            Button("Сбросить", role: .destructive) {
                NotificationService.cancelAllTasks()
                SampleData.wipe(context)
                SampleData.seed(context)
                Haptics.warning()
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Оценки, задачи и карточки вернутся к демо-набору. Имя и ключ останутся.")
        }
    }

    // MARK: - Profile

    private func profile(_ p: M3Palette) -> some View {
        HStack(spacing: 14) {
            Image("Avatar")
                .resizable()
                .scaledToFill()
                .frame(width: 64, height: 64)
                .clipShape(Circle())
                .overlay {
                    Circle()
                        .stroke(theme.isPlain ? Color(uiColor: .separator) : p.primary.opacity(0.35), lineWidth: 2)
                }
                .shadow(color: p.primary.opacity(theme.isPlain ? 0 : 0.2), radius: 10, y: 4)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(userName)
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(p.onSurface)
                    .lineLimit(1)
                Text("твой учебный уголок")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
            }

            Spacer()

            Button {
                nameDraft = userName
                showNameAlert = true
            } label: {
                Image(systemName: "pencil")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(p.onSurfaceVariant)
                    .frame(width: 38, height: 38)
                    .background(p.surfaceContainerHigh)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Stats

    private func stats(_ p: M3Palette) -> some View {
        let done = tasks.filter(\.isDone).count
        let minutes = sessions.reduce(0) { $0 + $1.minutes }
        let average = grades.weightedAverage

        return M3Card(padding: 16) {
            HStack(spacing: 0) {
                statTile(average.map { String(format: "%.1f", $0) } ?? "—", "средний", p)
                statTile("\(done)", "задач закрыто", p)
                statTile("\(minutes)", "минут фокуса", p)
            }
        }
    }

    private func statTile(_ value: String, _ title: String, _ p: M3Palette) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundStyle(p.onSurface)
            Text(title)
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .foregroundStyle(p.onSurfaceVariant)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Style

    private func styleCard(_ p: M3Palette) -> some View {
        M3Card(padding: 18, tone: .primary) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: theme.isPlain ? "paintbrush.slash.fill" : "paintbrush.pointed.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(p.onPrimaryContainer)
                        .frame(width: 46, height: 46)
                        .background(p.onPrimaryContainer.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 16, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Material You 3")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(p.onPrimaryContainer)
                        Text(theme.isPlain ? "стиль снят — системная вёрстка" : "динамические цвета и мягкие формы")
                            .font(.system(.caption2, design: .rounded))
                            .foregroundStyle(p.onPrimaryContainer.opacity(0.7))
                    }

                    Spacer()

                    Toggle("", isOn: Binding(
                        get: { !theme.isPlain },
                        set: { _ in theme.toggleStyle() }
                    ))
                    .labelsHidden()
                    .tint(p.primary)
                }

                Text("одна кнопка убирает весь кастомный стиль: цвета, скругления и фоновые пятна. вернуть можно так же.")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(p.onPrimaryContainer.opacity(0.72))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Menu

    private func menu(_ p: M3Palette) -> some View {
        VStack(spacing: 0) {
            menuRow(icon: "rectangle.stack.fill", title: "Карточки", subtitle: "повторение и память", tint: p.primary, p: p) {
                destination = .flashcards
            }
            divider(p)
            menuRow(icon: "timer", title: "Фокус", subtitle: "помодоро и статистика", tint: p.tertiary, p: p) {
                destination = .focus
            }
            divider(p)
            menuRow(
                icon: "building.columns.fill",
                title: "Школьный дневник",
                subtitle: school.hasSession ? "\(school.shortStatus) · пинг 60 сек" : "вход через Госуслуги",
                tint: p.tertiary,
                p: p
            ) {
                destination = .school
            }
            divider(p)
            menuRow(icon: "trophy.fill", title: "Достижения", subtitle: "маленькие победы", tint: p.secondary, p: p) {
                destination = .achievements
            }
            divider(p)
            menuRow(icon: "gearshape.fill", title: "Настройки", subtitle: "вид, AI, данные", tint: p.primary, p: p) {
                destination = .settings
            }
            divider(p)
            menuRow(icon: "info.circle.fill", title: "О Kiosuo", subtitle: "версия и лицензии", tint: p.onSurfaceVariant, p: p) {
                destination = .about
            }
        }
        .padding(.horizontal, 6)
        .background(p.surfaceContainer)
        .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 26, style: .continuous))
        .overlay {
            if !theme.isPlain {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(p.outlineVariant.opacity(0.35), lineWidth: 1)
            }
        }
    }

    private func menuRow(icon: String, title: String, subtitle: String, tint: Color, p: M3Palette, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.selection()
            action()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(tint)
                    .frame(width: 36, height: 36)
                    .background(tint.opacity(0.13))
                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 12, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(p.onSurface)
                    Text(subtitle)
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(p.onSurfaceVariant)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(p.onSurfaceVariant.opacity(0.45))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 11)
        }
        .buttonStyle(.plain)
    }

    private func divider(_ p: M3Palette) -> some View {
        Rectangle()
            .fill(p.outlineVariant.opacity(0.25))
            .frame(height: 1)
            .padding(.leading, 58)
    }

    // MARK: - Data

    private func dataCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Label("данные", systemImage: "externaldrive.fill")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)

                HStack(spacing: 8) {
                    ShareLink(item: exportJSON, subject: Text("Kiosuo export")) {
                        HStack(spacing: 6) {
                            Image(systemName: "square.and.arrow.up")
                            Text("Экспорт")
                        }
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(p.onSecondaryContainer)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(p.secondaryContainer)
                        .clipShape(Capsule())
                    }

                    Button {
                        showReset = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.counterclockwise")
                            Text("Сброс")
                        }
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(p.error)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(p.errorContainer.opacity(0.6))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Spacer()
                }

                Text("экспорт — это JSON с оценками, задачами и карточками. данные никуда не отправляются, кроме OpenAI при запросе к AI.")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var exportJSON: String {
        let iso = ISO8601DateFormatter()
        var payload: [String: Any] = [:]
        payload["app"] = "Kiosuo"
        payload["version"] = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"

        payload["subjects"] = subjects.map { subject -> [String: Any] in
            [
                "id": subject.id.uuidString,
                "name": subject.name,
                "color": subject.colorHex,
                "icon": subject.icon
            ]
        }
        payload["grades"] = grades.map { grade -> [String: Any] in
            [
                "subject": grade.subjectID.uuidString,
                "value": grade.value,
                "weight": grade.weight,
                "date": iso.string(from: grade.date),
                "note": grade.note
            ]
        }
        payload["tasks"] = tasks.map { task -> [String: Any] in
            [
                "title": task.title,
                "details": task.details,
                "due": iso.string(from: task.dueDate),
                "done": task.isDone,
                "priority": task.priority
            ]
        }
        payload["sessions"] = sessions.map { session -> [String: Any] in
            [
                "date": iso.string(from: session.date),
                "minutes": session.minutes,
                "label": session.label
            ]
        }
        payload["cards"] = cards.map { card -> [String: Any] in
            [
                "front": card.front,
                "back": card.back,
                "due": iso.string(from: card.dueDate),
                "reviews": card.reviews
            ]
        }

        guard let data = try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted, .sortedKeys]) else {
            return "{}"
        }
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    private func footer(_ p: M3Palette) -> some View {
        VStack(spacing: 3) {
            Text("Kiosuo")
                .font(.system(size: 11, weight: .black, design: .rounded))
                .tracking(2)
                .foregroundStyle(p.onSurfaceVariant.opacity(0.6))
            Text("версия \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0") · сделано с любовью")
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(p.onSurfaceVariant.opacity(0.5))
        }
        .padding(.top, 6)
    }
}

// MARK: - Achievements

struct AchievementsView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Grade.date, order: .reverse) private var grades: [Grade]
    @Query(sort: \StudyTask.dueDate) private var tasks: [StudyTask]
    @Query(sort: \StudySession.date, order: .reverse) private var sessions: [StudySession]
    @Query(sort: \Flashcard.dueDate) private var cards: [Flashcard]

    private var doneTasks: Int { tasks.filter(\.isDone).count }
    private var totalMinutes: Int { sessions.reduce(0) { $0 + $1.minutes } }
    private var reviews: Int { cards.reduce(0) { $0 + $1.reviews } }
    private var overdue: Int {
        tasks.filter { !$0.isDone && $0.dueDate < Date().startOfDay }.count
    }

    private var streak: Int {
        let calendar = Calendar.current
        var days = Set(sessions.map { calendar.startOfDay(for: $0.date) })
        for task in tasks where task.isDone {
            days.insert(calendar.startOfDay(for: task.dueDate))
        }
        var day = calendar.startOfDay(for: .now)
        if !days.contains(day), let yesterday = calendar.date(byAdding: .day, value: -1, to: day) {
            day = yesterday
        }
        var count = 0
        while days.contains(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    private var badges: [Badge] {
        [
            Badge(title: "первый шаг", text: "закрой одну задачу", icon: "checkmark.circle.fill", unlocked: doneTasks >= 1, tint: .kiosuoPink),
            Badge(title: "в ритме", text: "серия 3 дня", icon: "flame.fill", unlocked: streak >= 3, tint: .orange),
            Badge(title: "коллекционер", text: "10 оценок", icon: "star.fill", unlocked: grades.count >= 10, tint: .yellow),
            Badge(title: "100 минут", text: "суммарный фокус", icon: "timer", unlocked: totalMinutes >= 100, tint: .mint),
            Badge(title: "память", text: "20 повторений", icon: "brain.head.profile", unlocked: reviews >= 20, tint: .purple),
            Badge(title: "чистый лист", text: "нет просрочек", icon: "sparkles", unlocked: overdue == 0 && !tasks.isEmpty, tint: .blue)
        ]
    }

    var body: some View {
        let p = theme.palette(for: scheme)

        NavigationStack {
            ZStack {
                M3Backdrop()

                ScrollView {
                    VStack(spacing: 16) {
                        M3Card(padding: 18, tone: .primary) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("достижения")
                                        .font(.system(.headline, design: .rounded).weight(.bold))
                                        .foregroundStyle(p.onPrimaryContainer)
                                    Text("\(badges.filter(\.unlocked).count) из \(badges.count) открыто")
                                        .font(.system(.caption, design: .rounded))
                                        .foregroundStyle(p.onPrimaryContainer.opacity(0.7))
                                }
                                Spacer()
                                Text("\(badges.filter(\.unlocked).count)")
                                    .font(.system(size: 42, weight: .black, design: .rounded))
                                    .foregroundStyle(p.onPrimaryContainer)
                            }
                        }

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            ForEach(badges) { badge in
                                badgeCard(badge, p: p)
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("Достижения")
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
    }

    private func badgeCard(_ badge: Badge, p: M3Palette) -> some View {
        VStack(spacing: 8) {
            Image(systemName: badge.icon)
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(badge.unlocked ? badge.tint : p.onSurfaceVariant.opacity(0.4))
                .frame(width: 54, height: 54)
                .background((badge.unlocked ? badge.tint : p.onSurfaceVariant).opacity(0.13))
                .clipShape(Circle())

            Text(badge.title)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(badge.unlocked ? p.onSurface : p.onSurfaceVariant)
                .multilineTextAlignment(.center)

            Text(badge.text)
                .font(.system(size: 9, design: .rounded))
                .foregroundStyle(p.onSurfaceVariant)
                .multilineTextAlignment(.center)

            Image(systemName: badge.unlocked ? "checkmark.seal.fill" : "lock.fill")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(badge.unlocked ? p.primary : p.onSurfaceVariant.opacity(0.4))
        }
        .frame(maxWidth: .infinity)
        .padding(14)
        .background(p.surfaceContainer)
        .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 22, style: .continuous))
        .opacity(badge.unlocked ? 1 : 0.65)
    }
}

private struct Badge: Identifiable {
    let title: String
    let text: String
    let icon: String
    let unlocked: Bool
    let tint: Color
    var id: String { title }
}

// MARK: - About

struct AboutView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"
    }

    var body: some View {
        let p = theme.palette(for: scheme)

        NavigationStack {
            ZStack {
                M3Backdrop()

                ScrollView {
                    VStack(spacing: 18) {
                        Image("Logo")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 92, height: 92)
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .shadow(color: p.primary.opacity(0.3), radius: 20, y: 8)

                        VStack(spacing: 4) {
                            Text("Kiosuo")
                                .font(.system(size: 32, weight: .black, design: .rounded))
                                .foregroundStyle(p.onSurface)
                            Text("версия \(version)")
                                .font(.system(.caption, design: .rounded))
                                .foregroundStyle(p.onSurfaceVariant)
                        }

                        M3Card(padding: 18) {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("учись красиво")
                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                    .foregroundStyle(p.onSurface)
                                Text("Kiosuo — локальный учебный помощник: журнал оценок, задачи, фокус, карточки и AI. Без подключения к школьному дневнику и без облака: всё, что ты вводишь, хранится на телефоне.")
                                    .font(.system(.caption, design: .rounded))
                                    .foregroundStyle(p.onSurfaceVariant)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        M3Card(padding: 18) {
                            VStack(alignment: .leading, spacing: 12) {
                                Label("что внутри", systemImage: "shippingbox.fill")
                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                    .foregroundStyle(p.onSurface)
                                feature("AI-помощник на твоём ключе OpenAI")
                                feature("VISUAL-журнал оценок и графики")
                                feature("задачи, дедлайны и уведомления")
                                feature("фокус-таймер и статистика")
                                feature("карточки с интервальным повторением")
                                feature("Material You 3 и кнопка «снять стиль»")
                            }
                        }

                        M3Card(padding: 18) {
                            VStack(alignment: .leading, spacing: 10) {
                                Label("лицензии", systemImage: "doc.text.fill")
                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                    .foregroundStyle(p.onSurface)
                                Text("Kiosuo распространяется по MIT. OpenAI — отдельный сервис, оплата и лимиты на стороне твоего аккаунта. Иконка, аватар и ASCII-настроение — авторские.")
                                    .font(.system(.caption, design: .rounded))
                                    .foregroundStyle(p.onSurfaceVariant)
                                    .fixedSize(horizontal: false, vertical: true)
                                Link(destination: URL(string: "https://github.com/Gahaglet/kiosuo")!) {
                                    Label("github.com/Gahaglet/kiosuo", systemImage: "link")
                                        .font(.system(.caption, design: .rounded).weight(.semibold))
                                        .foregroundStyle(theme.isPlain ? Color.accentColor : p.primary)
                                }
                            }
                        }

                        Text("сделано с любовью для тех, кто учится.")
                            .font(.system(.caption2, design: .rounded))
                            .foregroundStyle(p.onSurfaceVariant.opacity(0.6))
                            .padding(.top, 4)
                    }
                    .padding(.horizontal, 22)
                    .padding(.vertical, 16)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("О Kiosuo")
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
    }

    private func feature(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.kiosuoPink)
            Text(text)
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(Color(uiColor: .label))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
