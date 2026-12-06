//
//  GradesView.swift
//  Kiosuo
//

import SwiftUI
import SwiftData
import Charts

struct GradesView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme

    @Query(sort: \Subject.createdAt) private var subjects: [Subject]
    @Query(sort: \Grade.date, order: .reverse) private var grades: [Grade]

    @State private var selectedSubject: Subject?
    @State private var showAddSubject = false
    @State private var showVisual = false

    var body: some View {
        let p = theme.palette(for: scheme)

        ZStack {
            M3Backdrop()

            ScrollView {
                VStack(spacing: 18) {
                    header(p)
                    overview(p)
                    subjectGrid(p)
                    recentGrades(p)
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 26)
            }
            .scrollIndicators(.hidden)
        }
        .sheet(item: $selectedSubject) { subject in
            GradeDetailView(subject: subject)
                .environmentObject(theme)
        }
        .sheet(isPresented: $showAddSubject) {
            AddSubjectView()
                .environmentObject(theme)
        }
        .fullScreenCover(isPresented: $showVisual) {
            VisualGradesView()
                .environmentObject(theme)
        }
    }

    // MARK: - Header

    private func header(_ p: M3Palette) -> some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Оценки")
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .foregroundStyle(p.onSurface)
                Text("журнал, графики и VISUAL")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
            }

            Spacer(minLength: 4)

            Button {
                Haptics.impact(.light)
                showVisual = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.system(size: 12, weight: .bold))
                    Text("VISUAL")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                }
                .foregroundStyle(p.onPrimaryContainer)
                .padding(.horizontal, 11)
                .padding(.vertical, 9)
                .background(p.primaryContainer)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Button {
                Haptics.impact(.light)
                showAddSubject = true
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

    // MARK: - Overview

    private func overview(_ p: M3Palette) -> some View {
        let average = grades.weightedAverage
        let best = subjectAverages.max { $0.average < $1.average }

        return M3Card(padding: 20, tone: .primary) {
            VStack(spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("общий средний")
                            .font(.system(.caption, design: .rounded).weight(.semibold))
                            .foregroundStyle(p.onPrimaryContainer.opacity(0.72))
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(average.map { String(format: "%.2f", $0) } ?? "—")
                                .font(.system(size: 46, weight: .black, design: .rounded))
                                .foregroundStyle(p.onPrimaryContainer)
                            Text("/ 5")
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .foregroundStyle(p.onPrimaryContainer.opacity(0.6))
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("\(grades.count)")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundStyle(p.onPrimaryContainer)
                        Text("оценок")
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundStyle(p.onPrimaryContainer.opacity(0.65))
                    }
                }

                if !subjectAverages.isEmpty {
                    Rectangle()
                        .fill(p.onPrimaryContainer.opacity(0.12))
                        .frame(height: 1)

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("лучший предмет")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(p.onPrimaryContainer.opacity(0.65))
                            Text(best?.subject.name ?? "—")
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .foregroundStyle(p.onPrimaryContainer)
                        }
                        Spacer()
                        if let best {
                            Text(String(format: "%.1f", best.average))
                                .font(.system(.title3, design: .rounded).weight(.black))
                                .foregroundStyle(p.onPrimaryContainer)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Subject grid

    private func subjectGrid(_ p: M3Palette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("предметы", subtitle: subjects.isEmpty ? "пока пусто" : "\(subjects.count) в журнале")

            if subjects.isEmpty {
                M3Card(padding: 18) {
                    VStack(spacing: 12) {
                        Image(systemName: "books.vertical")
                            .font(.system(size: 30, weight: .semibold))
                            .foregroundStyle(p.primary)
                        Text("добавь первый предмет")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(p.onSurface)
                        Text("и начни собирать свой VISUAL-журнал.")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(p.onSurfaceVariant)
                        M3Button("Добавить предмет", icon: "plus") {
                            showAddSubject = true
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(subjects) { subject in
                        subjectCard(subject, p: p)
                    }
                }
            }
        }
    }

    private func subjectCard(_ subject: Subject, p: M3Palette) -> some View {
        let subjectGrades = subject.grades(in: grades)
        let average = subjectGrades.weightedAverage
        let tint = Color(hex: subject.colorHex)

        return Button {
            Haptics.impact(.light)
            selectedSubject = subject
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: subject.icon)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(tint)
                        .frame(width: 34, height: 34)
                        .background(tint.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 12, style: .continuous))
                    Spacer()
                    Text("\(subjectGrades.count)")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(p.onSurfaceVariant)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(p.surfaceContainerHigh)
                        .clipShape(Capsule())
                }

                Text(subject.name)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(average.map { String(format: "%.1f", $0) } ?? "—")
                        .font(.system(size: 30, weight: .black, design: .rounded))
                        .foregroundStyle(p.onSurface)
                    Text("/5")
                        .font(.system(.caption2, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onSurfaceVariant)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(p.surfaceContainerHighest)
                        Capsule()
                            .fill(tint)
                            .frame(width: max(6, geo.size.width * CGFloat((average ?? 0) / 5)))
                    }
                }
                .frame(height: 5)
            }
            .padding(14)
            .background(p.surfaceContainer)
            .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 24, style: .continuous))
            .overlay {
                if !theme.isPlain {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(p.outlineVariant.opacity(0.35), lineWidth: 1)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Recent

    private func recentGrades(_ p: M3Palette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("последние оценки")

            if grades.isEmpty {
                M3Card(padding: 16) {
                    Text("пока нет оценок. открой предмет и добавь первую.")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(p.onSurfaceVariant)
                }
            } else {
                VStack(spacing: 8) {
                    ForEach(Array(grades.prefix(6))) { grade in
                        if let subject = subjects.first(where: { $0.id == grade.subjectID }) {
                            Button {
                                Haptics.impact(.light)
                                selectedSubject = subject
                            } label: {
                                gradeRow(grade, subject: subject, p: p)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func gradeRow(_ grade: Grade, subject: Subject, p: M3Palette) -> some View {
        HStack(spacing: 12) {
            Text("\(grade.value)")
                .font(.system(.headline, design: .rounded).weight(.black))
                .foregroundStyle(p.gradeColor(grade.value))
                .frame(width: 38, height: 38)
                .background(p.gradeColor(grade.value).opacity(0.14))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(subject.name)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(p.onSurface)
                Text(grade.note.isEmpty ? Fmt.day.string(from: grade.date) : grade.note)
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            Text(Fmt.day.string(from: grade.date))
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(p.onSurfaceVariant)
        }
        .padding(12)
        .background(p.surfaceContainer)
        .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 20, style: .continuous))
    }

    // MARK: - Data

    private var subjectAverages: [SubjectAverage] {
        subjects.compactMap { subject in
            let subjectGrades = subject.grades(in: grades)
            guard let average = subjectGrades.weightedAverage else { return nil }
            return SubjectAverage(subject: subject, average: average, count: subjectGrades.count)
        }
    }
}

private struct SubjectAverage: Identifiable {
    let subject: Subject
    let average: Double
    let count: Int
    var id: UUID { subject.id }
}
