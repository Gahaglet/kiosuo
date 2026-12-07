//
//  HomeView.swift
//  Kiosuo
//

import SwiftUI
import SwiftData
import Charts

struct HomeView: View {
    @Binding var selectedTab: AppTab

    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var school: SchoolSessionStore
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelContext) private var context

    @AppStorage("kiosuo.userName") private var userName = "друг"

    @Query(sort: \Subject.createdAt) private var subjects: [Subject]
    @Query(sort: \Grade.date, order: .reverse) private var grades: [Grade]
    @Query(sort: \StudyTask.dueDate) private var tasks: [StudyTask]
    @Query(sort: \StudySession.date, order: .reverse) private var sessions: [StudySession]

    @State private var showFocus = false
    @State private var showSchool: Bool = {
        #if DEBUG
        return SmokeSupport.wantsSchoolSheet
        #else
        return false
        #endif
    }()
    @State private var tipIndex = 0

    private let tips = [
        "Повтори тему вслух — активное вспоминание работает лучше перечитывания.",
        "25 минут фокуса и 5 минут паузы. Мозгу нужен воздух, а не героизм.",
        "Начни с самого неприятного предмета. Пока есть силы — есть и результат.",
        "Объясни тему воображаемому другу. Если получилось — ты правда понял.",
        "Перед домашкой убери телефон в другую комнату. Сила воли — плохой план, среда — хороший.",
        "Маленькая задача лучше идеального плана. Сделай первые пять минут."
    ]

    var body: some View {
        let p = theme.palette(for: scheme)

        NavigationStack {
            ZStack {
                M3Backdrop()

                ScrollView {
                    VStack(spacing: 18) {
                        header(p)
                        heroCard(p)
                        SchoolStatusCard { showSchool = true }
                        quickActions(p)
                        nextTaskSection(p)
                        weekChart(p)
                        tipCard(p)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                    .padding(.bottom, 26)
                }
                .scrollIndicators(.hidden)
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showFocus) {
                FocusView()
                    .environmentObject(theme)
            }
            .sheet(isPresented: $showSchool) {
                SchoolView()
                    .environmentObject(theme)
                    .environmentObject(school)
            }
        }
    }

    // MARK: - Header

    private func header(_ p: M3Palette) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Image("Avatar")
                .resizable()
                .scaledToFill()
                .frame(width: 52, height: 52)
                .clipShape(Circle())
                .overlay {
                    Circle()
                        .stroke(theme.isPlain ? Color(uiColor: .separator) : p.primary.opacity(0.35), lineWidth: 2)
                }
                .shadow(color: p.primary.opacity(theme.isPlain ? 0 : 0.18), radius: 10, y: 4)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(greeting + ",")
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                    .foregroundStyle(p.onSurfaceVariant)
                Text(userName)
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .foregroundStyle(p.onSurface)
                    .lineLimit(1)
                Text(Fmt.fullDay.string(from: .now))
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
            }

            Spacer(minLength: 4)

            Button {
                theme.toggleStyle()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: theme.isPlain ? "paintbrush.slash.fill" : "paintbrush.pointed.fill")
                        .font(.system(size: 13, weight: .bold))
                    Text(theme.isPlain ? "вернуть" : "снять стиль")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                }
                .foregroundStyle(p.onSecondaryContainer)
                .padding(.horizontal, 11)
                .padding(.vertical, 9)
                .background(p.secondaryContainer)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(theme.isPlain ? "Вернуть Material You 3" : "Снять стиль Material You 3")
        }
    }

    // MARK: - Hero

    private func heroCard(_ p: M3Palette) -> some View {
        let average = grades.weightedAverage ?? 0
        let averageText = grades.isEmpty ? "—" : String(format: "%.1f", average)
        let progress = grades.isEmpty ? 0 : min(1, max(0, average / 5))

        return M3Card(padding: 20, tone: .primary) {
            VStack(spacing: 16) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("средний балл")
                            .font(.system(.caption, design: .rounded).weight(.semibold))
                            .foregroundStyle(p.onPrimaryContainer.opacity(0.75))
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(averageText)
                                .font(.system(size: 52, weight: .black, design: .rounded))
                                .foregroundStyle(p.onPrimaryContainer)
                            Text("/ 5")
                                .font(.system(.title3, design: .rounded).weight(.bold))
                                .foregroundStyle(p.onPrimaryContainer.opacity(0.6))
                        }
                        Text(grades.isEmpty ? "добавь первую оценку" : "\(grades.count) оценок · \(subjects.count) предметов")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(p.onPrimaryContainer.opacity(0.7))
                    }

                    Spacer()

                    ZStack {
                        ProgressRing(
                            progress: progress,
                            lineWidth: 10,
                            colors: theme.isPlain ? [p.primary, p.tertiary] : [p.onPrimaryContainer, p.primary]
                        )
                        .frame(width: 82, height: 82)
                        Text(grades.isEmpty ? "0%" : "\(Int(round(progress * 100)))%")
                            .font(.system(.caption, design: .rounded).weight(.black))
                            .foregroundStyle(p.onPrimaryContainer)
                    }
                }

                Rectangle()
                    .fill(p.onPrimaryContainer.opacity(0.12))
                    .frame(height: 1)

                HStack(spacing: 0) {
                    stat("серия", "\(streak) \(dayWord(streak))", p)
                    stat("сегодня", "\(todayMinutes) мин", p)
                    stat("в фокусе", "\(totalMinutes) мин", p)
                }
            }
        }
    }

    private func stat(_ title: String, _ value: String, _ p: M3Palette) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(p.onPrimaryContainer.opacity(0.6))
            Text(value)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(p.onPrimaryContainer)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Quick actions

    private func quickActions(_ p: M3Palette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("быстрые действия")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                quickAction("Спросить AI", icon: "sparkles", tint: p.primary, p: p) {
                    selectedTab = .ai
                }
                quickAction("Оценки", icon: "plus.forwardslash.minus", tint: p.tertiary, p: p) {
                    selectedTab = .grades
                }
                quickAction("Домашка", icon: "checklist", tint: p.secondary, p: p) {
                    selectedTab = .tasks
                }
                quickAction("Фокус", icon: "timer", tint: p.primary, p: p) {
                    showFocus = true
                }
            }
        }
    }

    private func quickAction(_ title: String, icon: String, tint: Color, p: M3Palette, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.impact(.light)
            action()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(tint)
                    .frame(width: 38, height: 38)
                    .background(tint.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 13, style: .continuous))
                Text(title)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(p.onSurface)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
            }
            .padding(12)
            .background(p.surfaceContainer)
            .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 22, style: .continuous))
            .overlay {
                if !theme.isPlain {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(p.outlineVariant.opacity(0.35), lineWidth: 1)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Next task

    private func nextTaskSection(_ p: M3Palette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("дальше по плану", actionTitle: "все дела") {
                selectedTab = .tasks
            }

            if let task = nextTask {
                M3Card(padding: 14) {
                    HStack(spacing: 12) {
                        Button {
                            toggle(task)
                        } label: {
                            Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(task.isDone ? p.primary : p.outline)
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(task.title)
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .foregroundStyle(p.onSurface)
                                .strikethrough(task.isDone, color: p.onSurfaceVariant)
                            HStack(spacing: 6) {
                                if let subject = subject(for: task) {
                                    Text(subject.name)
                                        .font(.system(size: 10, weight: .bold, design: .rounded))
                                        .foregroundStyle(Color(hex: subject.colorHex))
                                }
                                Text("·")
                                    .foregroundStyle(p.onSurfaceVariant)
                                Text(task.dueDate.dayLabel)
                                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                                    .foregroundStyle(task.dueDate.isPast && !task.isDone ? p.error : p.onSurfaceVariant)
                            }
                        }

                        Spacer(minLength: 0)

                        priorityDot(task.priority, p: p)
                    }
                }
            } else {
                M3Card(padding: 16) {
                    HStack(spacing: 10) {
                        Image(systemName: "sparkles")
                            .foregroundStyle(p.primary)
                        Text("на сегодня всё чисто. можно выдохнуть.")
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundStyle(p.onSurfaceVariant)
                        Spacer(minLength: 0)
                    }
                }
            }
        }
    }

    // MARK: - Week chart

    private func weekChart(_ p: M3Palette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("фокус за неделю", subtitle: "\(weekTotal) минут за 7 дней")

            M3Card(padding: 16) {
                if weekTotal == 0 {
                    HStack(spacing: 10) {
                        Image(systemName: "timer")
                            .foregroundStyle(p.primary)
                        Text("запусти первый таймер — график появится здесь.")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(p.onSurfaceVariant)
                        Spacer(minLength: 0)
                    }
                    .frame(height: 110)
                } else {
                    Chart(weekData) { day in
                        BarMark(
                            x: .value("День", day.label),
                            y: .value("Минуты", day.minutes)
                        )
                        .foregroundStyle(p.primary.gradient)
                        .cornerRadius(7)
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                            AxisGridLine().foregroundStyle(p.outlineVariant.opacity(0.35))
                            AxisValueLabel()
                                .font(.system(size: 9, design: .rounded))
                                .foregroundStyle(p.onSurfaceVariant)
                        }
                    }
                    .chartXAxis {
                        AxisMarks { value in
                            AxisValueLabel()
                                .font(.system(size: 9, weight: .semibold, design: .rounded))
                                .foregroundStyle(p.onSurfaceVariant)
                        }
                    }
                    .frame(height: 140)
                }
            }
        }
    }

    // MARK: - Tip

    private func tipCard(_ p: M3Palette) -> some View {
        M3Card(padding: 18, tone: .tertiary) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("совет дня", systemImage: "lightbulb.fill")
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onTertiaryContainer.opacity(0.8))
                    Spacer()
                    Button {
                        Haptics.selection()
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                            tipIndex = (tipIndex + 1) % tips.count
                        }
                    } label: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(p.onTertiaryContainer)
                    }
                    .buttonStyle(.plain)
                }
                Text(tips[tipIndex])
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                    .foregroundStyle(p.onTertiaryContainer)
                    .fixedSize(horizontal: false, vertical: true)
                    .id(tipIndex)
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
            }
        }
    }

    // MARK: - Data

    private var nextTask: StudyTask? {
        tasks
            .filter { !$0.isDone }
            .sorted { $0.dueDate < $1.dueDate }
            .first
    }

    private var streak: Int {
        let calendar = Calendar.current
        var days = Set(sessions.map { calendar.startOfDay(for: $0.date) })
        for task in tasks where task.isDone {
            days.insert(calendar.startOfDay(for: task.dueDate))
        }

        var day = calendar.startOfDay(for: .now)
        if !days.contains(day) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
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

    private var todayMinutes: Int {
        sessions.filter { $0.date.isToday }.reduce(0) { $0 + $1.minutes }
    }

    private var totalMinutes: Int {
        sessions.reduce(0) { $0 + $1.minutes }
    }

    private var weekTotal: Int {
        weekData.reduce(0) { $0 + $1.minutes }
    }

    private var weekData: [DayFocus] {
        let calendar = Calendar.current
        return (0..<7).reversed().map { offset in
            let date = calendar.date(byAdding: .day, value: -offset, to: .now) ?? .now
            let start = calendar.startOfDay(for: date)
            let minutes = sessions
                .filter { calendar.isDate($0.date, inSameDayAs: start) }
                .reduce(0) { $0 + $1.minutes }
            return DayFocus(label: Fmt.weekday.string(from: start), minutes: minutes)
        }
    }

    private func subject(for task: StudyTask) -> Subject? {
        guard let id = task.subjectID else { return nil }
        return subjects.first { $0.id == id }
    }

    private func toggle(_ task: StudyTask) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            task.isDone.toggle()
        }
        if task.isDone {
            NotificationService.cancelTask(id: task.id)
            Haptics.success()
        } else {
            if task.dueDate > .now {
                NotificationService.scheduleTask(id: task.id, title: task.title, dueDate: task.dueDate)
            }
            Haptics.impact(.light)
        }
        try? context.save()
    }

    private func priorityDot(_ priority: Int, p: M3Palette) -> some View {
        Circle()
            .fill(priority == 2 ? p.error : priority == 1 ? p.primary : p.outline)
            .frame(width: 8, height: 8)
            .padding(6)
            .background(p.surfaceContainerHigh)
            .clipShape(Circle())
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        switch hour {
        case 5..<12: return "доброе утро"
        case 12..<18: return "добрый день"
        case 18..<23: return "добрый вечер"
        default: return "не спится"
        }
    }

    private func dayWord(_ count: Int) -> String {
        let mod10 = count % 10
        let mod100 = count % 100
        if mod10 == 1 && mod100 != 11 { return "день" }
        if (2...4).contains(mod10) && !(12...14).contains(mod100) { return "дня" }
        return "дней"
    }
}

private struct DayFocus: Identifiable {
    let label: String
    let minutes: Int
    var id: String { label }
}
