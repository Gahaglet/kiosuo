//
//  VisualGradesView.swift
//  Kiosuo
//
//  Full-screen presentation mode: big numbers, subject colors, no editing.
//

import SwiftUI
import SwiftData

struct VisualGradesView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Subject.createdAt) private var subjects: [Subject]
    @Query(sort: \Grade.date, order: .reverse) private var grades: [Grade]

    @State private var appeared = false

    private var average: Double? { grades.weightedAverage }

    var body: some View {
        ZStack {
            background

            ScrollView {
                VStack(spacing: 24) {
                    header
                    bigAverage
                    subjectCards
                    footer
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 34)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.82).delay(0.08)) {
                appeared = true
            }
        }
    }

    private var background: some View {
        let first = subjects.first.map { Color(hex: $0.colorHex) } ?? .kiosuoPink
        let second = subjects.dropFirst().first.map { Color(hex: $0.colorHex) } ?? Color(hex: "#B388FF")

        return ZStack {
            LinearGradient(
                colors: [Color(hex: "#120018"), Color(hex: "#260833"), Color(hex: "#08000E")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(first.opacity(0.32))
                .frame(width: 340, height: 340)
                .blur(radius: 110)
                .offset(x: -150, y: -320)

            Circle()
                .fill(second.opacity(0.22))
                .frame(width: 300, height: 300)
                .blur(radius: 110)
                .offset(x: 170, y: 260)
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text("VISUAL")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .tracking(4)
                    .foregroundStyle(.white.opacity(0.55))
                Text("твой журнал")
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
            }
            Spacer()
            Button {
                Haptics.impact(.light)
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(.white.opacity(0.12))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private var bigAverage: some View {
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(average.map { String(format: "%.1f", $0) } ?? "—")
                    .font(.system(size: 96, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                Text("/ 5")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundStyle(.white.opacity(0.45))
            }
            Text("средний балл")
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(.white.opacity(0.55))
            Text("\(grades.count) оценок · \(subjects.count) предметов")
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(.white.opacity(0.35))
                .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .scaleEffect(appeared ? 1 : 0.9)
        .opacity(appeared ? 1 : 0)
    }

    private var subjectCards: some View {
        VStack(spacing: 12) {
            ForEach(subjects) { subject in
                subjectCard(subject)
            }

            if subjects.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "chart.bar")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.4))
                    Text("пока пусто")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundStyle(.white.opacity(0.7))
                    Text("добавь предметы и оценки — VISUAL заполнится сам.")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(.white.opacity(0.4))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
            }
        }
    }

    private func subjectCard(_ subject: Subject) -> some View {
        let subjectGrades = grades.filter { $0.subjectID == subject.id }
        let avg = subjectGrades.weightedAverage
        let tint = Color(hex: subject.colorHex)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: subject.icon)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(tint)
                    .frame(width: 36, height: 36)
                    .background(tint.opacity(0.18))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Text(subject.name)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Spacer()

                Text(avg.map { String(format: "%.1f", $0) } ?? "—")
                    .font(.system(.title2, design: .rounded).weight(.black))
                    .foregroundStyle(.white)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.white.opacity(0.10))
                    Capsule()
                        .fill(tint)
                        .frame(width: appeared ? max(6, geo.size.width * CGFloat((avg ?? 0) / 5)) : 0)
                }
            }
            .frame(height: 6)

            HStack(spacing: 6) {
                ForEach(Array(subjectGrades.prefix(6))) { grade in
                    Text("\(grade.value)")
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .foregroundStyle(tint)
                        .frame(width: 22, height: 22)
                        .background(tint.opacity(0.14))
                        .clipShape(Circle())
                }
                Spacer()
                Text("\(subjectGrades.count) оценок")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.35))
            }
        }
        .padding(16)
        .background(.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(.white.opacity(0.08), lineWidth: 1)
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 12)
    }

    private var footer: some View {
        VStack(spacing: 4) {
            Text("Kiosuo")
                .font(.system(size: 10, weight: .black, design: .rounded))
                .tracking(2)
                .foregroundStyle(.white.opacity(0.25))
            Text("локальный журнал · \(Fmt.fullDay.string(from: .now))")
                .font(.system(size: 9, design: .rounded))
                .foregroundStyle(.white.opacity(0.2))
        }
        .padding(.top, 6)
    }
}
