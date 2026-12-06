//
//  AddSubjectView.swift
//  Kiosuo
//

import SwiftUI
import SwiftData

struct AddSubjectView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var icon = "book.closed"
    @State private var colorHex = "#FF6FB5"

    private let icons = [
        "function", "text.book.closed", "globe", "building.columns",
        "atom", "chevron.left.forwardslash.chevron.right", "flask", "leaf",
        "books.vertical", "person.3", "music.note", "paintpalette",
        "brain.head.profile", "language", "ruler", "clock"
    ]

    private let colors = [
        "#FF6FB5", "#B388FF", "#7FB8FF", "#64F0C8",
        "#FFB38A", "#FFD86B", "#F48FB1", "#A5D6A7",
        "#CE93D8", "#80CBC4", "#FF8A65", "#90CAF9"
    ]

    var body: some View {
        let p = theme.palette(for: scheme)

        NavigationStack {
            ZStack {
                M3Backdrop()

                ScrollView {
                    VStack(spacing: 16) {
                        preview(p)
                        nameCard(p)
                        iconCard(p)
                        colorCard(p)

                        M3Button("Добавить предмет", icon: "plus") {
                            save()
                        }
                        .disabled(trimmedName.isEmpty)
                        .opacity(trimmedName.isEmpty ? 0.5 : 1)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("Новый предмет")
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

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func preview(_ p: M3Palette) -> some View {
        M3Card(padding: 18, tone: .primary) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(Color(hex: colorHex))
                    .frame(width: 56, height: 56)
                    .background(Color(hex: colorHex).opacity(0.16))
                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 18, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(trimmedName.isEmpty ? "новый предмет" : trimmedName)
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onPrimaryContainer)
                        .lineLimit(1)
                    Text("так он будет выглядеть в журнале")
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(p.onPrimaryContainer.opacity(0.65))
                }

                Spacer()

                Text("—")
                    .font(.system(size: 30, weight: .black, design: .rounded))
                    .foregroundStyle(p.onPrimaryContainer.opacity(0.7))
            }
        }
    }

    private func nameCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("название")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurfaceVariant)
                TextField("например, География", text: $name)
                    .textInputAutocapitalization(.words)
                    .font(.system(.body, design: .rounded).weight(.medium))
                    .padding(12)
                    .background(p.surfaceContainerHigh)
                    .foregroundStyle(p.onSurface)
                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 14, style: .continuous))
            }
        }
    }

    private func iconCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Text("иконка")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurfaceVariant)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 8)], spacing: 8) {
                    ForEach(icons, id: \.self) { symbol in
                        Button {
                            Haptics.selection()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                icon = symbol
                            }
                        } label: {
                            Image(systemName: symbol)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(icon == symbol ? p.onPrimary : p.onSurfaceVariant)
                                .frame(width: 42, height: 42)
                                .background(icon == symbol ? p.primary : p.surfaceContainerHigh)
                                .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func colorCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Text("цвет")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurfaceVariant)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 40), spacing: 10)], spacing: 10) {
                    ForEach(colors, id: \.self) { hex in
                        Button {
                            Haptics.selection()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                colorHex = hex
                            }
                        } label: {
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 36, height: 36)
                                .overlay {
                                    if colorHex == hex {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 13, weight: .black))
                                            .foregroundStyle(.white)
                                    }
                                }
                                .overlay {
                                    Circle()
                                        .stroke(p.onSurface.opacity(colorHex == hex ? 0.35 : 0), lineWidth: 2)
                                        .padding(-3)
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func save() {
        let trimmed = trimmedName
        guard !trimmed.isEmpty else { return }
        context.insert(Subject(name: trimmed, colorHex: colorHex, icon: icon))
        try? context.save()
        Haptics.success()
        dismiss()
    }
}
