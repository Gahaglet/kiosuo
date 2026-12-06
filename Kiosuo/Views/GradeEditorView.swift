//
//  GradeEditorView.swift
//  Kiosuo
//

import SwiftUI
import SwiftData

struct GradeEditorView: View {
    let subject: Subject
    let grade: Grade?

    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var value: Int
    @State private var weight: Double
    @State private var date: Date
    @State private var note: String

    init(subject: Subject, grade: Grade? = nil, initialValue: Int = 5, initialWeight: Double = 1) {
        self.subject = subject
        self.grade = grade
        _value = State(initialValue: grade?.value ?? initialValue)
        _weight = State(initialValue: grade?.weight ?? initialWeight)
        _date = State(initialValue: grade?.date ?? .now)
        _note = State(initialValue: grade?.note ?? "")
    }

    var body: some View {
        let p = theme.palette(for: scheme)

        NavigationStack {
            ZStack {
                M3Backdrop()

                ScrollView {
                    VStack(spacing: 16) {
                        valueCard(p)
                        detailsCard(p)

                        M3Button("Сохранить", icon: "checkmark") {
                            save()
                        }

                        if grade != nil {
                            M3Button("Удалить оценку", icon: "trash", kind: .outline) {
                                delete()
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle(grade == nil ? "Новая оценка" : "Оценка")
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

    private func valueCard(_ p: M3Palette) -> some View {
        M3Card(padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("оценка", systemImage: "star.fill")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onSurface)
                    Spacer()
                    Text(subject.name)
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(Color(hex: subject.colorHex))
                }

                HStack(spacing: 8) {
                    ForEach(1...5, id: \.self) { number in
                        Button {
                            Haptics.selection()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
                                value = number
                            }
                        } label: {
                            Text("\(number)")
                                .font(.system(.title3, design: .rounded).weight(.black))
                                .foregroundStyle(value == number ? p.onPrimary : p.gradeColor(number))
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(value == number ? p.primary : p.gradeColor(number).opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 18, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func detailsCard(_ p: M3Palette) -> some View {
        M3Card(padding: 18) {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("вес")
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onSurfaceVariant)
                    Picker("Вес", selection: $weight) {
                        Text("обычная").tag(1.0)
                        Text("×2").tag(2.0)
                        Text("×3").tag(3.0)
                    }
                    .pickerStyle(.segmented)
                    .tint(Color(hex: subject.colorHex))
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("дата")
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onSurfaceVariant)
                    DatePicker("Дата", selection: $date, displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .labelsHidden()
                        .tint(Color(hex: subject.colorHex))
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("заметка")
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onSurfaceVariant)
                    TextField("контрольная, ответ у доски…", text: $note, axis: .vertical)
                        .lineLimit(2...5)
                        .font(.system(.subheadline, design: .rounded))
                        .padding(12)
                        .background(p.surfaceContainerHigh)
                        .foregroundStyle(p.onSurface)
                        .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 14, style: .continuous))
                }
            }
        }
    }

    private func save() {
        if let grade {
            grade.value = value
            grade.weight = weight
            grade.date = date
            grade.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            context.insert(
                Grade(
                    subjectID: subject.id,
                    value: value,
                    weight: weight,
                    date: date,
                    note: note.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            )
        }
        try? context.save()
        Haptics.success()
        dismiss()
    }

    private func delete() {
        guard let grade else { return }
        context.delete(grade)
        try? context.save()
        Haptics.warning()
        dismiss()
    }
}
