//
//  AISettingsView.swift
//  Kiosuo
//

import SwiftUI

struct AISettingsView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss

    @AppStorage("kiosuo.aiModel") private var model = "gpt-4o-mini"
    @AppStorage("kiosuo.demoMode") private var demoMode = true

    @State private var key = KeychainStore.read() ?? ""
    @State private var revealKey = false
    @State private var saved = false
    @State private var testState: TestState = .idle

    private struct ModelOption: Identifiable {
        let id: String
        let title: String
        let note: String
    }

    private let models: [ModelOption] = [
        ModelOption(id: "gpt-4o-mini", title: "gpt-4o-mini", note: "быстро и дёшево"),
        ModelOption(id: "gpt-4o", title: "gpt-4o", note: "умнее, дороже"),
        ModelOption(id: "gpt-4.1-mini", title: "gpt-4.1-mini", note: "баланс"),
        ModelOption(id: "gpt-5-mini", title: "gpt-5-mini", note: "новое поколение")
    ]

    private enum TestState: Equatable {
        case idle
        case testing
        case success(String)
        case failure(String)
    }

    var body: some View {
        let p = theme.palette(for: scheme)

        NavigationStack {
            ZStack {
                M3Backdrop()

                ScrollView {
                    VStack(spacing: 16) {
                        keyCard(p)
                        modelCard(p)
                        demoCard(p)
                        testCard(p)
                        infoCard(p)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("AI")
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

    private func keyCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("ключ OpenAI", systemImage: "key.fill")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onSurface)
                    Spacer()
                    if KeychainStore.hasKey {
                        Text("сохранён")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(p.primary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(p.primaryContainer)
                            .clipShape(Capsule())
                    }
                }

                HStack(spacing: 8) {
                    Group {
                        if revealKey {
                            TextField("sk-...", text: $key)
                        } else {
                            SecureField("sk-...", text: $key)
                        }
                    }
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(.caption, design: .monospaced))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)
                    .background(p.surfaceContainerHigh)
                    .foregroundStyle(p.onSurface)
                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 14, style: .continuous))

                    Button {
                        revealKey.toggle()
                    } label: {
                        Image(systemName: revealKey ? "eye.slash" : "eye")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(p.onSurfaceVariant)
                            .frame(width: 40, height: 40)
                            .background(p.surfaceContainerHigh)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 8) {
                    M3Button(saved ? "Сохранено" : "Сохранить", icon: saved ? "checkmark" : "square.and.arrow.down", kind: .filled) {
                        KeychainStore.save(key.trimmingCharacters(in: .whitespacesAndNewlines))
                        Haptics.success()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            saved = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            withAnimation { saved = false }
                        }
                    }

                    if KeychainStore.hasKey {
                        M3Button("Удалить", icon: "trash", kind: .outline) {
                            KeychainStore.delete()
                            key = ""
                            Haptics.warning()
                        }
                    }
                }

                Text("ключ лежит в Keychain и уходит только на api.openai.com. в коде приложения его нет.")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func modelCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Label("модель", systemImage: "cpu")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)

                Menu {
                    ForEach(models) { item in
                        Button {
                            model = item.id
                            testState = .idle
                        } label: {
                            if model == item.id {
                                Label(item.title, systemImage: "checkmark")
                            } else {
                                Text(item.title)
                            }
                        }
                    }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(model)
                                .font(.system(.subheadline, design: .monospaced).weight(.semibold))
                                .foregroundStyle(p.onSurface)
                            Text(models.first(where: { $0.id == model })?.note ?? "своя модель")
                                .font(.system(.caption2, design: .rounded))
                                .foregroundStyle(p.onSurfaceVariant)
                        }
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(p.onSurfaceVariant)
                    }
                    .padding(12)
                    .background(p.surfaceContainerHigh)
                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 14, style: .continuous))
                }
                .buttonStyle(.plain)

                Text("если модель недоступна на твоём аккаунте — выбери gpt-4o-mini.")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
            }
        }
    }

    private func demoCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            Toggle(isOn: $demoMode) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("демо-режим")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onSurface)
                    Text("локальные ответы, даже если ключ не работает.")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(p.onSurfaceVariant)
                }
            }
            .tint(theme.isPlain ? .accentColor : p.primary)
        }
    }

    private func testCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Label("проверка связи", systemImage: "antenna.radiowaves.left.and.right")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)

                switch testState {
                case .idle:
                    Text("отправим один короткий запрос, чтобы проверить ключ и модель.")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(p.onSurfaceVariant)
                case .testing:
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small).tint(p.primary)
                        Text("проверяю…")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(p.onSurfaceVariant)
                    }
                case .success(let message):
                    Label(message.isEmpty ? "работает" : message, systemImage: "checkmark.circle.fill")
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(p.primary)
                case .failure(let message):
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(p.error)
                        .fixedSize(horizontal: false, vertical: true)
                }

                M3Button("Проверить", icon: "bolt.fill", kind: .tonal) {
                    testConnection()
                }
                .disabled(testState == .testing || key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)
            }
        }
    }

    private func infoCard(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Label("как это работает", systemImage: "info.circle")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)
                Text("Kiosuo отправляет только твои сообщения и системную инструкцию. история чата хранится локально на телефоне. ключ можно удалить в любой момент.")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
                Link(destination: URL(string: "https://platform.openai.com/api-keys")!) {
                    Label("открыть OpenAI API keys", systemImage: "arrow.up.right.square")
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(theme.isPlain ? Color.accentColor : p.primary)
                }
            }
        }
    }

    private func testConnection() {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            testState = .failure("сначала вставь ключ")
            return
        }
        testState = .testing

        Task { @MainActor in
            do {
                var received = ""
                try await OpenAIService.shared.stream(
                    messages: [
                        AIMessage(role: "system", content: "Ответь одним коротким словом по-русски."),
                        AIMessage(role: "user", content: "работает?")
                    ],
                    apiKey: trimmed,
                    model: model
                ) { chunk in
                    received += chunk
                }
                let answer = received.trimmingCharacters(in: .whitespacesAndNewlines)
                testState = .success(answer.isEmpty ? "ответ получен" : answer)
                Haptics.success()
            } catch {
                testState = .failure(error.localizedDescription)
                Haptics.warning()
            }
        }
    }
}
