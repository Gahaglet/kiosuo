//
//  GradeDetailView.swift
//  Kiosuo
//

import SwiftUI
import SwiftData
import Charts

struct GradeDetailView: View {
    let subject: Subject

    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Grade.date, order: .reverse) private var allGrades: [Grade]

    @State private var showAddGrade = false
    @State private var editingGrade: Grade?
    @State private var showDeleteSubject = false
    @State private var hypotheticalValue = 5
    @State private var hypotheticalWeight = 1.0
    @State private var appeared = false

    private var grades: [Grade] {
        allGrades.filter { $0.subjectID == subject.id }
    }

    private var average: Double? { grades.weightedAverage }
    private var tint: Color { Color(hex: subject.colorHex) }

    var body: some View {
        let p = theme.palette(for: scheme)

        NavigationStack {
            ZStack {
                M3Backdrop()

                ScrollView {
                    VStack(spacing: 16) {
                        hero(p)
                        chartCard(p)
                        whatIfCard(p)
                        gradesList(p)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle(subject.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Готово") { dismiss() }
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(theme.isPlain ? Color.accentColor : p.primary)
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            showAddGrade = true
                        } label: {
                            Label("Добавить оценку", systemImage: "plus")
                        }
                        Button(role: .destructive) {
                            showDeleteSubject = true
                        } label: {
                            Label("Удалить предмет", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(theme.isPlain ? Color.accentColor : p.primary)
                    }
                }
            }
            .toolbarBackground(p.surface.opacity(0.95), for: .navigationBar)
            .sheet(isPresented: $showAddGrade) {
                GradeEditorView(
                    subject: subject,
                    initialValue: hypotheticalValue,
                    initialWeight: hypotheticalWeight
                )
                    .environmentObject(theme)
            }
            .sheet(item: $editingGrade) { grade in
                GradeEditorView(subject: subject, grade: grade)
                    .environmentObject(theme)
            }
            .alert("Удалить предмет?", isPresented: $showDeleteSubject) {
                Button("Удалить", role: .destructive) {
                    deleteSubject()
                }
                Button("Отмена", role: .cancel) {}
            } message: {
                Text("Все оценки «\(subject.name)» тоже исчезнут. Это локальные данные, отменить нельзя.")
            }
        }
    }

    // MARK: - Hero

    private func hero(_ p: M3Palette) -> some View {
        M3Card(padding: 20, tone: .primary) {
            HStack(alignment: .center, spacing: 14) {
                Image(systemName: subject.icon)
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(tint)
                    .frame(width: 58, height: 58)
                    .background(tint.opacity(0.16))
                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 18, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(subject.name)
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onPrimaryContainer)
                        .lineLimit(1)
                    Text("\(grades.count) оценок · вес учитывается")
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(p.onPrimaryContainer.opacity(0.65))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(average.map { String(format: "%.2f", $0) } ?? "—")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(p.onPrimaryContainer)
                    Text("средний")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(p.onPrimaryContainer.opacity(0.65))
                }
            }
        }
    }

    // MARK: - Chart

    private func chartCard(_ p: M3Palette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("динамика", subtitle: "оценки по датам")

            M3Card(padding: 16) {
                if grades.count < 2 {
                    HStack(spacing: 10) {
                        Image(systemName: "chart.line.uptrend.xyaxis")
                            .foregroundStyle(tint)
                        Text("добавь ещё одну оценку — и здесь появится график.")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(p.onSurfaceVariant)
                        Spacer(minLength: 0)
                    }
                    .frame(height: 90)
                } else {
                    Chart(grades.sorted { $0.date < $1.date }) { grade in
                        LineMark(
                            x: .value("Дата", grade.date),
                            y: .value("Оценка", grade.value)
                        )
                        .foregroundStyle(tint)
                        .interpolationMethod(.catmullRom)

                        AreaMark(
                            x: .value("Дата", grade.date),
                            y: .value("Оценка", grade.value)
                        )
                        .foregroundStyle(tint.opacity(0.12))
                        .interpolationMethod(.catmullRom)

                        PointMark(
                            x: .value("Дата", grade.date),
                            y: .value("Оценка", grade.value)
                        )
                        .foregroundStyle(tint)
                        .symbolSize(46)
                    }
                    .chartYScale(domain: 1...5)
                    .chartYAxis {
                        AxisMarks(values: [1, 2, 3, 4, 5]) { value in
                            AxisGridLine().foregroundStyle(p.outlineVariant.opacity(0.3))
                            AxisValueLabel()
                                .font(.system(size: 9, design: .rounded))
                                .foregroundStyle(p.onSurfaceVariant)
                        }
                    }
                    .chartXAxis {
                        AxisMarks(values: .automatic(desiredCount: 4)) { value in
                            AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                                .font(.system(size: 9, design: .rounded))
                                .foregroundStyle(p.onSurfaceVariant)
                        }
                    }
                    .frame(height: 170)
                }
            }
        }
    }

    // MARK: - What if

    private func whatIfCard(_ p: M3Palette) -> some View {
        let projected = projectedAverage

        return VStack(alignment: .leading, spacing: 10) {
            SectionHeader("а что если?", subtitle: "симулятор без изменения журнала")

            M3Card(padding: 16) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        ForEach(1...5, id: \.self) { value in
                            Button {
                                Haptics.selection()
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    hypotheticalValue = value
                                }
                            } label: {
                                Text("\(value)")
                                    .font(.system(.subheadline, design: .rounded).weight(.black))
                                    .foregroundStyle(hypotheticalValue == value ? p.onPrimary : p.gradeColor(value))
                                    .frame(width: 42, height: 42)
                                    .background(hypotheticalValue == value ? p.primary : p.gradeColor(value).opacity(0.14))
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Picker("Вес", selection: $hypotheticalWeight) {
                        Text("×1").tag(1.0)
                        Text("×2").tag(2.0)
                        Text("×3").tag(3.0)
                    }
                    .pickerStyle(.segmented)
                    .tint(tint)

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("сейчас")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(p.onSurfaceVariant)
                            Text(average.map { String(format: "%.2f", $0) } ?? "—")
                                .font(.system(.title3, design: .rounded).weight(.black))
                                .foregroundStyle(p.onSurface)
                        }
                        Spacer()
                        Image(systemName: "arrow.right")
                            .foregroundStyle(p.onSurfaceVariant)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("если добавить \(hypotheticalValue)")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(p.onSurfaceVariant)
                            Text(projected.map { String(format: "%.2f", $0) } ?? "—")
                                .font(.system(.title3, design: .rounded).weight(.black))
                                .foregroundStyle(tint)
                        }
                    }
                    .padding(12)
                    .background(p.surfaceContainerHigh)
                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 16, style: .continuous))

                    if let projected, let average {
                        let delta = projected - average
                        Text(delta >= 0 ? "+\(String(format: "%.2f", delta)) к среднему" : "\(String(format: "%.2f", delta)) к среднему")
                            .font(.system(.caption, design: .rounded).weight(.semibold))
                            .foregroundStyle(delta >= 0 ? p.primary : p.error)
                    }

                    M3Button("Добавить оценку", icon: "plus", kind: .tonal) {
                        showAddGrade = true
                    }
                }
            }
        }
    }

    // MARK: - List

    private func gradesList(_ p: M3Palette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("все оценки", actionTitle: "добавить") {
                showAddGrade = true
            }

            if grades.isEmpty {
                M3Card(padding: 18) {
                    VStack(spacing: 10) {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(tint)
                        Text("здесь пока пусто")
                            .font(.system(.subheadline, design: .rounded).weight(.bold))
                            .foregroundStyle(p.onSurface)
                        Text("добавь первую оценку — и средний начнёт считаться.")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(p.onSurfaceVariant)
                            .multilineTextAlignment(.center)
                        M3Button("Добавить оценку", icon: "plus") {
                            showAddGrade = true
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            } else {
                VStack(spacing: 8) {
                    ForEach(grades) { grade in
                        Button {
                            editingGrade = grade
                        } label: {
                            gradeRow(grade, p: p)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button {
                                editingGrade = grade
                            } label: {
                                Label("Редактировать", systemImage: "pencil")
                            }
                            Button(role: .destructive) {
                                delete(grade)
                            } label: {
                                Label("Удалить", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
    }

    private func gradeRow(_ grade: Grade, p: M3Palette) -> some View {
        HStack(spacing: 12) {
            Text("\(grade.value)")
                .font(.system(.headline, design: .rounded).weight(.black))
                .foregroundStyle(p.gradeColor(grade.value))
                .frame(width: 38, height: 38)
                .background(p.gradeColor(grade.value).opacity(0.14))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(grade.note.isEmpty ? "оценка" : grade.note)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(p.onSurface)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(Fmt.day.string(from: grade.date))
                    if grade.weight > 1 {
                        Text("×\(Int(grade.weight))")
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(p.surfaceContainerHigh)
                            .clipShape(Capsule())
                    }
                }
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(p.onSurfaceVariant)
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(p.onSurfaceVariant.opacity(0.5))
        }
        .padding(12)
        .background(p.surfaceContainer)
        .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 20, style: .continuous))
    }

    // MARK: - Data / actions

    private var projectedAverage: Double? {
        guard !grades.isEmpty else { return nil }
        let totalWeight = grades.reduce(0.0) { $0 + max(0.1, $1.weight) } + hypotheticalWeight
        guard totalWeight > 0 else { return nil }
        let sum = grades.reduce(0.0) { $0 + Double($1.value) * max(0.1, $1.weight) }
            + Double(hypotheticalValue) * hypotheticalWeight
        return sum / totalWeight
    }

    private func delete(_ grade: Grade) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            context.delete(grade)
        }
        try? context.save()
        Haptics.warning()
    }

    private func deleteSubject() {
        for grade in grades {
            context.delete(grade)
        }
        context.delete(subject)
        try? context.save()
        Haptics.warning()
        dismiss()
    }
}
