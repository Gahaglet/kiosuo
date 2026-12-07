//
//  OnboardingView.swift
//  Kiosuo
//

import SwiftUI
import SwiftData

struct OnboardingView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var school: SchoolSessionStore
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelContext) private var context

    @AppStorage("kiosuo.hasOnboarded") private var hasOnboarded = false
    @AppStorage("kiosuo.userName") private var storedName = ""

    @State private var step = 0
    @State private var name = ""
    @State private var selectedSubjects: Set<String> = ["Математика", "Русский", "Английский"]
    @State private var apiKey = ""
    @State private var demoMode = true
    @State private var appeared = false
    @State private var showSchoolLogin = false

    init() {
        #if DEBUG
        _step = State(initialValue: SmokeSupport.onboardingStep ?? 0)
        #endif
    }

    private struct SubjectOption: Identifiable {
        let name: String
        let icon: String
        let hex: String
        var id: String { name }
    }

    private let subjectOptions: [SubjectOption] = [
        SubjectOption(name: "Математика", icon: "function", hex: "#FF6FB5"),
        SubjectOption(name: "Русский", icon: "text.book.closed", hex: "#B388FF"),
        SubjectOption(name: "Английский", icon: "globe", hex: "#7FB8FF"),
        SubjectOption(name: "История", icon: "building.columns", hex: "#FFB38A"),
        SubjectOption(name: "Физика", icon: "atom", hex: "#64F0C8"),
        SubjectOption(name: "Информатика", icon: "chevron.left.forwardslash.chevron.right", hex: "#FFD86B"),
        SubjectOption(name: "Химия", icon: "flask", hex: "#A5D6A7"),
        SubjectOption(name: "Биология", icon: "leaf", hex: "#80CBC4"),
        SubjectOption(name: "Литература", icon: "books.vertical", hex: "#F48FB1"),
        SubjectOption(name: "Обществознание", icon: "person.3", hex: "#CE93D8")
    ]

    var body: some View {
        ZStack {
            M3Backdrop()

            VStack(spacing: 0) {
                progress
                    .padding(.top, 12)
                    .padding(.horizontal, 24)

                ScrollView {
                    VStack(spacing: 26) {
                        content
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    .padding(.bottom, 40)
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.85)) {
                appeared = true
            }
        }
        .sheet(isPresented: $showSchoolLogin) {
            SchoolLoginView()
                .environmentObject(theme)
                .environmentObject(school)
        }
    }

    private var progress: some View {
        let p = theme.palette(for: scheme)
        return HStack(spacing: 6) {
            ForEach(0..<5, id: \.self) { index in
                Capsule()
                    .fill(index <= step ? (theme.isPlain ? Color.accentColor : p.primary) : p.outlineVariant.opacity(0.5))
                    .frame(width: index == step ? 24 : 8, height: 8)
                    .animation(.spring(response: 0.35, dampingFraction: 0.8), value: step)
            }
            Spacer()
            if step > 0 {
                Button {
                    Haptics.selection()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                        step -= 1
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(p.onSurfaceVariant)
                        .padding(9)
                        .background(p.surfaceContainerHigh)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch step {
        case 0: welcome
        case 1: profile
        case 2: aiSetup
        case 3: schoolSetup
        default: finish
        }
    }

    // MARK: - Steps

    private var welcome: some View {
        let p = theme.palette(for: scheme)
        return VStack(spacing: 24) {
            Image("Avatar")
                .resizable()
                .scaledToFill()
                .frame(width: 112, height: 112)
                .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 16 : 30, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: theme.isPlain ? 16 : 30, style: .continuous)
                        .stroke(theme.isPlain ? Color(uiColor: .separator) : p.primary.opacity(0.35), lineWidth: 2)
                }
                .shadow(color: p.primary.opacity(theme.isPlain ? 0 : 0.35), radius: 24, y: 10)
                .scaleEffect(appeared ? 1 : 0.8)
                .opacity(appeared ? 1 : 0)

            VStack(spacing: 8) {
                Text("Kiosuo")
                    .font(.system(size: 44, weight: .black, design: .rounded))
                    .foregroundStyle(p.onSurface)
                Text("учись красиво.")
                    .font(.system(.title3, design: .rounded).weight(.medium))
                    .foregroundStyle(p.onSurfaceVariant)
            }

            VStack(spacing: 10) {
                featureRow(icon: "sparkles", title: "AI-помощник", text: "объяснит тему, соберёт план и проверит решение")
                featureRow(icon: "chart.bar.fill", title: "VISUAL оценки", text: "журнал, графики и «а что если» без таблиц")
                featureRow(icon: "building.columns.fill", title: "Школьный дневник", text: "вход через Госуслуги и пинг сессии")
                featureRow(icon: "paintbrush.pointed.fill", title: "Material You 3", text: "и одна кнопка, чтобы снять весь стиль")
            }
            .padding(.top, 4)

            M3Button("Начать", icon: "arrow.right") {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
                    step = 1
                }
            }
            .padding(.top, 6)
        }
    }

    private var profile: some View {
        let p = theme.palette(for: scheme)
        return VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 6) {
                Text("как тебя звать?")
                    .font(.system(size: 30, weight: .black, design: .rounded))
                    .foregroundStyle(p.onSurface)
                Text("это только для приветствия на главной.")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
            }

            TextField("например, Саша", text: $name)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .font(.system(.body, design: .rounded).weight(.medium))
                .padding(16)
                .background(p.surfaceContainerHigh)
                .foregroundStyle(p.onSurface)
                .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 20, style: .continuous))

            VStack(alignment: .leading, spacing: 12) {
                Text("что учишь?")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)
                Text("выбери хотя бы один предмет — остальное можно добавить потом.")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 8)], alignment: .leading, spacing: 8) {
                    ForEach(subjectOptions) { option in
                        M3Chip(
                            option.name,
                            icon: option.icon,
                            selected: selectedSubjects.contains(option.name)
                        ) {
                            if selectedSubjects.contains(option.name) {
                                selectedSubjects.remove(option.name)
                            } else {
                                selectedSubjects.insert(option.name)
                            }
                        }
                    }
                }
            }

            M3Button("Дальше", icon: "arrow.right") {
                if selectedSubjects.isEmpty {
                    selectedSubjects = ["Математика", "Русский", "Английский"]
                }
                withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
                    step = 2
                }
            }
            .disabled(selectedSubjects.isEmpty)
            .opacity(selectedSubjects.isEmpty ? 0.5 : 1)
        }
    }

    private var aiSetup: some View {
        let p = theme.palette(for: scheme)
        return VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 6) {
                Text("подключим AI?")
                    .font(.system(size: 30, weight: .black, design: .rounded))
                    .foregroundStyle(p.onSurface)
                Text("ключ OpenAI хранится в Keychain и уходит только в OpenAI. без ключа работает демо-режим.")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("API-ключ")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurfaceVariant)
                SecureField("sk-...", text: $apiKey)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(.body, design: .monospaced))
                    .padding(16)
                    .background(p.surfaceContainerHigh)
                    .foregroundStyle(p.onSurface)
                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 20, style: .continuous))

                Link(destination: URL(string: "https://platform.openai.com/api-keys")!) {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.up.right.square")
                        Text("где взять ключ")
                    }
                    .font(.system(.caption, design: .rounded).weight(.semibold))
                    .foregroundStyle(theme.isPlain ? Color.accentColor : p.primary)
                }
            }

            Toggle(isOn: $demoMode) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("демо-режим")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(p.onSurface)
                    Text("локальные ответы, если ключа нет или он не работает.")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(p.onSurfaceVariant)
                }
            }
            .tint(theme.isPlain ? .accentColor : p.primary)
            .padding(16)
            .background(p.surfaceContainer)
            .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 20, style: .continuous))

            M3Button("Дальше", icon: "arrow.right") {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
                    step = 3
                }
            }

            Button("пропустить — добавлю позже") {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
                    step = 3
                }
            }
            .font(.system(.caption, design: .rounded).weight(.semibold))
            .foregroundStyle(p.onSurfaceVariant)
            .frame(maxWidth: .infinity)
        }
    }

    private var schoolSetup: some View {
        let p = theme.palette(for: scheme)
        return VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 6) {
                Text("подключим дневник?")
                    .font(.system(size: 30, weight: .black, design: .rounded))
                    .foregroundStyle(p.onSurface)
                Text("Kiosuo откроет настоящий pwa.kiasuo.ru и даст войти через Госуслуги. Приложение не подделывает школьный дневник — оно просто держит твою сессию активной.")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }

            M3Card(padding: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        Image(systemName: school.hasSession ? "checkmark.seal.fill" : "building.columns.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(school.hasSession ? p.primary : p.tertiary)
                            .frame(width: 46, height: 46)
                            .background((school.hasSession ? p.primary : p.tertiary).opacity(0.13))
                            .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 9 : 15, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(school.hasSession ? "дневник подключён" : "вход через Госуслуги")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(p.onSurface)
                            Text(school.hasSession ? "\(school.statusTitle) · \(school.lastPingLabel)" : "логин и SMS-код вводятся на сайте ESIA")
                                .font(.system(.caption2, design: .rounded))
                                .foregroundStyle(p.onSurfaceVariant)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 0)
                    }

                    Text(school.hasSession
                         ? "Пока Kiosuo открыт, раз в минуту уходит авторизованный запрос к diaryapi.kiasuo.ru. Пароль приложение не видит — в Keychain лежит только токен сессии."
                         : "Пароль вводится на сайте Госуслуг и не попадает в Kiosuo. После входа приложение сохранит токен в Keychain и будет пинговать дневник каждую минуту, пока открыто.")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(p.onSurfaceVariant)
                        .fixedSize(horizontal: false, vertical: true)

                    M3Button(school.hasSession ? "Открыть дневник" : "Войти в дневник", icon: "arrow.up.right", kind: .tonal) {
                        showSchoolLogin = true
                    }
                }
            }

            M3Button("Дальше", icon: "arrow.right") {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
                    step = 4
                }
            }

            Button("пропустить — подключу позже") {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
                    step = 4
                }
            }
            .font(.system(.caption, design: .rounded).weight(.semibold))
            .foregroundStyle(p.onSurfaceVariant)
            .frame(maxWidth: .infinity)
        }
    }

    private var finish: some View {
        let p = theme.palette(for: scheme)
        let chosen = selectedSubjects.isEmpty ? 3 : selectedSubjects.count
        return VStack(spacing: 24) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 64, weight: .bold))
                .foregroundStyle(theme.isPlain ? Color.accentColor : p.primary)
                .symbolEffect(.bounce, value: step)

            VStack(spacing: 8) {
                Text("всё готово")
                    .font(.system(size: 32, weight: .black, design: .rounded))
                    .foregroundStyle(p.onSurface)
                Text("\(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "друг" : name), \(chosen) предмета, \(demoMode && apiKey.isEmpty ? "демо-AI" : "AI на связи"), дневник \(school.hasSession ? "подключён" : "позже").")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .multilineTextAlignment(.center)
            }

            M3Card(tone: .primary) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "paintbrush.pointed.fill")
                        Text("Material You 3")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                        Spacer()
                        Text(theme.isPlain ? "выкл" : "вкл")
                            .font(.system(.caption, design: .rounded).weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(theme.isPlain ? Color.white.opacity(0.18) : p.onPrimaryContainer.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    Text("Одна кнопка в приложении убирает весь кастомный стиль и оставляет чистую системную вёрстку.")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(theme.isPlain ? p.onPrimary : p.onPrimaryContainer.opacity(0.8))
                    M3Button(theme.isPlain ? "Вернуть стиль" : "Снять стиль", icon: "wand.and.stars", kind: .outline) {
                        theme.toggleStyle()
                    }
                }
            }

            M3Button("Войти в Kiosuo", icon: "arrow.right") {
                finishOnboarding()
            }
        }
    }

    // MARK: - Helpers

    private func featureRow(icon: String, title: String, text: String) -> some View {
        let p = theme.palette(for: scheme)
        return HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(theme.isPlain ? Color.accentColor : p.onPrimaryContainer)
                .frame(width: 42, height: 42)
                .background(theme.isPlain ? Color.accentColor.opacity(0.12) : p.primaryContainer)
                .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 14, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)
                Text(text)
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(theme.isPlain ? Color(uiColor: .secondarySystemBackground) : p.surfaceContainer)
        .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 22, style: .continuous))
    }

    private func finishOnboarding() {
        let finalName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        storedName = finalName.isEmpty ? "друг" : finalName

        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !key.isEmpty {
            KeychainStore.save(key)
        }
        UserDefaults.standard.set(demoMode, forKey: "kiosuo.demoMode")

        let descriptor = FetchDescriptor<Subject>()
        let count = (try? context.fetchCount(descriptor)) ?? 0
        if count == 0 {
            createStarterData()
        }

        Haptics.success()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
            hasOnboarded = true
        }
    }

    private func createStarterData() {
        let chosen = subjectOptions.filter { selectedSubjects.contains($0.name) }
        let options = chosen.isEmpty ? Array(subjectOptions.prefix(3)) : chosen

        for option in options {
            let subject = Subject(name: option.name, colorHex: option.hex, icon: option.icon)
            context.insert(subject)

            let values = [5, 4, 5]
            for (index, value) in values.enumerated() {
                context.insert(
                    Grade(
                        subjectID: subject.id,
                        value: value,
                        weight: index == 0 ? 2 : 1,
                        date: Calendar.current.date(byAdding: .day, value: -(values.count - index), to: .now) ?? .now,
                        note: index == 0 ? "старт" : ""
                    )
                )
            }
        }

        context.insert(
            StudyTask(
                title: "Добавить первую домашку",
                details: "Нажми «+» на вкладке «Дела»",
                dueDate: .now,
                priority: 1
            )
        )
        context.insert(
            StudyTask(
                title: "Повторить конспект",
                details: "10 минут на главные тезисы",
                dueDate: Calendar.current.date(byAdding: .day, value: 2, to: .now) ?? .now,
                priority: 0
            )
        )

        let deck = Deck(name: "Мои карточки")
        context.insert(deck)
        let starterCards = [
            ("improve", "улучшать"),
            ("although", "хотя"),
            ("research", "исследование"),
            ("available", "доступный"),
            ("achieve", "достигать"),
            ("however", "однако")
        ]
        for (front, back) in starterCards {
            context.insert(Flashcard(deckID: deck.id, front: front, back: back))
        }

        for offset in [1, 3, 5, 6] {
            context.insert(
                StudySession(
                    date: Calendar.current.date(byAdding: .day, value: -offset, to: .now) ?? .now,
                    minutes: offset == 3 ? 50 : 25,
                    label: "Фокус"
                )
            )
        }

        try? context.save()
    }
}
