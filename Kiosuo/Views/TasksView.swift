//
//  TasksView.swift
//  Kiosuo
//

import SwiftUI
import SwiftData

enum TaskFilter: String, CaseIterable, Identifiable {
    case active
    case today
    case done

    var id: String { rawValue }

    var title: String {
        switch self {
        case .active: return "Активные"
        case .today: return "Сегодня"
        case .done: return "Готово"
        }
    }

    var icon: String {
        switch self {
        case .active: return "flame"
        case .today: return "sun.max"
        case .done: return "checkmark.circle"
        }
    }
}

struct TasksView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelContext) private var context

    @Query(sort: \StudyTask.dueDate) private var tasks: [StudyTask]
    @Query(sort: \Subject.createdAt) private var subjects: [Subject]

    @State private var filter: TaskFilter = .active
    @State private var showAddTask = false
    @State private var editingTask: StudyTask?

    var body: some View {
        let p = theme.palette(for: scheme)

        ZStack {
            M3Backdrop()

            ScrollView {
                VStack(spacing: 16) {
                    header(p)
                    stats(p)
                    filters(p)
                    content(p)
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 26)
            }
            .scrollIndicators(.hidden)
        }
        .sheet(isPresented: $showAddTask) {
            TaskEditorView()
                .environmentObject(theme)
        }
        .sheet(item: $editingTask) { task in
            TaskEditorView(task: task)
                .environmentObject(theme)
        }
    }

    // MARK: - Header

    private func header(_ p: M3Palette) -> some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Дела")
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .foregroundStyle(p.onSurface)
                Text("домашка, дедлайны и планы")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
            }
            Spacer()
            Button {
                Haptics.impact(.light)
                showAddTask = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 15, weight: .black))
                    .foregroundStyle(p.onPrimary)
                    .frame(width: 38, height: 38)
                    .background(p.primary)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Stats

    private func stats(_ p: M3Palette) -> some View {
        let active = tasks.filter { !$0.isDone }
        let overdue = active.filter { $0.dueDate < Date().startOfDay }
        let done = tasks.filter(\.isDone)

        return M3Card(padding: 16, tone: .primary) {
            HStack(spacing: 0) {
                statTile("\(active.count)", "активных", p)
                statTile("\(overdue.count)", "просрочено", p)
                statTile("\(done.count)", "готово", p)
            }
        }
    }

    private func statTile(_ value: String, _ title: String, _ p: M3Palette) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 26, weight: .black, design: .rounded))
                .foregroundStyle(p.onPrimaryContainer)
            Text(title)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(p.onPrimaryContainer.opacity(0.65))
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Filters

    private func filters(_ p: M3Palette) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(TaskFilter.allCases) { item in
                    M3Chip(item.title, icon: item.icon, selected: filter == item) {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                            filter = item
                        }
                    }
                }
            }
        }
    }

    // MARK: - Content

    @ViewBuilder
    private func content(_ p: M3Palette) -> some View {
        switch filter {
        case .active:
            let active = tasks.filter { !$0.isDone }
            let overdue = active.filter { $0.dueDate < Date().startOfDay }
            let today = active.filter { $0.dueDate.isToday }
            let upcoming = active.filter { $0.dueDate > Date().startOfDay && !$0.dueDate.isToday }

            if active.isEmpty {
                emptyState(p, title: "всё сделано", text: "активных дел нет. можно запустить фокус или добавить новое.")
            } else {
                VStack(spacing: 16) {
                    if !overdue.isEmpty {
                        section("просрочено", tasks: overdue, tint: p.error, p: p)
                    }
                    if !today.isEmpty {
                        section("сегодня", tasks: today, tint: p.primary, p: p)
                    }
                    if !upcoming.isEmpty {
                        section("скоро", tasks: upcoming, tint: p.tertiary, p: p)
                    }
                }
            }

        case .today:
            let today = tasks.filter { $0.dueDate.isToday }
            if today.isEmpty {
                emptyState(p, title: "на сегодня пусто", text: "ни одной задачи с дедлайном на сегодня.")
            } else {
                section("сегодня", tasks: today, tint: p.primary, p: p)
            }

        case .done:
            let done = tasks.filter(\.isDone)
            if done.isEmpty {
                emptyState(p, title: "пока ничего не закрыто", text: "отмечай задачи галочкой — они появятся здесь.")
            } else {
                section("готово", tasks: done, tint: p.primary, p: p)
            }
        }
    }

    private func section(_ title: String, tasks: [StudyTask], tint: Color, p: M3Palette) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Circle().fill(tint).frame(width: 7, height: 7)
                Text(title)
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurfaceVariant)
                Spacer()
                Text("\(tasks.count)")
                    .font(.system(.caption2, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurfaceVariant)
            }
            .padding(.horizontal, 4)

            VStack(spacing: 8) {
                ForEach(tasks) { task in
                    taskRow(task, p: p)
                }
            }
        }
    }

    private func taskRow(_ task: StudyTask, p: M3Palette) -> some View {
        let subject = task.subjectID.flatMap { id in subjects.first { $0.id == id } }

        return HStack(spacing: 12) {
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
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(task.isDone ? p.onSurfaceVariant : p.onSurface)
                    .strikethrough(task.isDone, color: p.onSurfaceVariant)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 6) {
                    if let subject {
                        Text(subject.name)
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundStyle(Color(hex: subject.colorHex))
                    }
                    if subject != nil {
                        Text("·")
                            .foregroundStyle(p.onSurfaceVariant)
                    }
                    Text(task.dueDate.dayLabel)
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(task.dueDate.isPast && !task.isDone ? p.error : p.onSurfaceVariant)
                    if task.priority == 2 {
                        Text("важно")
                            .font(.system(size: 8, weight: .black, design: .rounded))
                            .foregroundStyle(p.error)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(p.errorContainer)
                            .clipShape(Capsule())
                    }
                }
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(p.onSurfaceVariant.opacity(0.45))
        }
        .padding(12)
        .background(p.surfaceContainer)
        .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 20, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture {
            editingTask = task
        }
        .contextMenu {
            Button {
                editingTask = task
            } label: {
                Label("Редактировать", systemImage: "pencil")
            }
            Button(role: .destructive) {
                delete(task)
            } label: {
                Label("Удалить", systemImage: "trash")
            }
        }
    }

    private func emptyState(_ p: M3Palette, title: String, text: String) -> some View {
        M3Card(padding: 22) {
            VStack(spacing: 10) {
                Image(systemName: "checkmark.seal")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(p.primary)
                Text(title)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)
                Text(text)
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .multilineTextAlignment(.center)
                M3Button("Добавить задачу", icon: "plus") {
                    showAddTask = true
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Actions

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

    private func delete(_ task: StudyTask) {
        NotificationService.cancelTask(id: task.id)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            context.delete(task)
        }
        try? context.save()
        Haptics.warning()
    }
}

// MARK: - Editor

struct TaskEditorView: View {
    let task: StudyTask?

    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Subject.createdAt) private var subjects: [Subject]

    @State private var title: String
    @State private var details: String
    @State private var dueDate: Date
    @State private var priority: Int
    @State private var subjectID: UUID?

    init(task: StudyTask? = nil) {
        self.task = task
        _title = State(initialValue: task?.title ?? "")
        _details = State(initialValue: task?.details ?? "")
        _priority = State(initialValue: task?.priority ?? 1)
        _subjectID = State(initialValue: task?.subjectID)
        let fallback = Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now
        let nine = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: fallback) ?? fallback
        _dueDate = State(initialValue: task?.dueDate ?? nine)
    }

    var body: some View {
        let p = theme.palette(for: scheme)

        NavigationStack {
            ZStack {
                M3Backdrop()

                ScrollView {
                    VStack(spacing: 16) {
                        titleCard(p)
                        subjectCard(p)
                        dueCard(p)
                        priorityCard(p)

                        M3Button(task == nil ? "Добавить задачу" : "Сохранить", icon: "checkmark") {
                            save()
                        }

                        if task != nil {
                            M3Button("Удалить задачу", icon: "trash", kind: .outline) {
                                delete()
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle(task == nil ? "Новая задача" : "Задача")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(theme.isPlain ? Color.accentColor : p.primary)
                }
            }
            .toolbarBackground(p.surface.opacity(0.95), for: .navigationBar)
        }
    }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func titleCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Text("что нужно сделать")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurfaceVariant)
                TextField("например, домашка по математике", text: $title, axis: .vertical)
                    .lineLimit(1...3)
                    .font(.system(.body, design: .rounded).weight(.medium))
                    .padding(12)
                    .background(p.surfaceContainerHigh)
                    .foregroundStyle(p.onSurface)
                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 14, style: .continuous))

                TextField("детали, номера страниц, ссылки…", text: $details, axis: .vertical)
                    .lineLimit(2...5)
                    .font(.system(.subheadline, design: .rounded))
                    .padding(12)
                    .background(p.surfaceContainerHigh)
                    .foregroundStyle(p.onSurface)
                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 14, style: .continuous))
            }
        }
    }

    private func subjectCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Text("предмет")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurfaceVariant)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        M3Chip("без предмета", icon: "tray", selected: subjectID == nil) {
                            subjectID = nil
                        }
                        ForEach(subjects) { subject in
                            M3Chip(
                                subject.name,
                                icon: subject.icon,
                                selected: subjectID == subject.id
                            ) {
                                subjectID = subject.id
                            }
                        }
                    }
                }
            }
        }
    }

    private func dueCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            HStack {
                Label("срок", systemImage: "calendar")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)
                Spacer()
                DatePicker(
                    "Срок",
                    selection: $dueDate,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.compact)
                .labelsHidden()
                .tint(theme.isPlain ? .accentColor : p.primary)
            }
        }
    }

    private func priorityCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Text("приоритет")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurfaceVariant)

                HStack(spacing: 8) {
                    priorityChip(0, title: "низкий", color: p.outline, p: p)
                    priorityChip(1, title: "обычный", color: p.primary, p: p)
                    priorityChip(2, title: "важно", color: p.error, p: p)
                }
            }
        }
    }

    private func priorityChip(_ value: Int, title: String, color: Color, p: M3Palette) -> some View {
        Button {
            Haptics.selection()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                priority = value
            }
        } label: {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 7, height: 7)
                Text(title)
                    .font(.system(.caption, design: .rounded).weight(.semibold))
            }
            .foregroundStyle(priority == value ? p.onSecondaryContainer : p.onSurfaceVariant)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity)
            .background(priority == value ? p.secondaryContainer : p.surfaceContainerHigh)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func save() {
        let trimmed = trimmedTitle
        guard !trimmed.isEmpty else { return }

        let target: StudyTask
        if let task {
            task.title = trimmed
            task.details = details.trimmingCharacters(in: .whitespacesAndNewlines)
            task.dueDate = dueDate
            task.priority = priority
            task.subjectID = subjectID
            target = task
        } else {
            target = StudyTask(
                title: trimmed,
                details: details.trimmingCharacters(in: .whitespacesAndNewlines),
                dueDate: dueDate,
                priority: priority,
                subjectID: subjectID
            )
            context.insert(target)
        }

        try? context.save()
        NotificationService.cancelTask(id: target.id)

        if !target.isDone, dueDate > .now {
            let id = target.id
            let title = target.title
            let date = target.dueDate
            Task {
                let granted = await NotificationService.requestPermission()
                if granted {
                    NotificationService.scheduleTask(id: id, title: title, dueDate: date)
                }
            }
        }

        Haptics.success()
        dismiss()
    }

    private func delete() {
        guard let task else { return }
        NotificationService.cancelTask(id: task.id)
        context.delete(task)
        try? context.save()
        Haptics.warning()
        dismiss()
    }
}
