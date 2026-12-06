//
//  AITutorView.swift
//  Kiosuo
//

import SwiftUI
import SwiftData
import UIKit

struct AITutorView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelContext) private var context

    @Query(sort: \ChatMessage.createdAt) private var allMessages: [ChatMessage]
    @Query(sort: \ChatThread.updatedAt, order: .reverse) private var threads: [ChatThread]

    @AppStorage("kiosuo.aiModel") private var model = "gpt-4o-mini"
    @AppStorage("kiosuo.demoMode") private var demoMode = true

    @State private var activeThreadID: UUID?
    @State private var input = ""
    @State private var streamingText = ""
    @State private var isSending = false
    @State private var errorText: String?
    @State private var lastPrompt = ""
    @State private var showSettings = false
    @State private var currentTask: Task<Void, Never>?

    private let prompts = [
        ("Объясни теорему Пифагора", "function"),
        ("Составь план на неделю", "calendar"),
        ("Сделай квиз по английскому", "questionmark.bubble"),
        ("Проверь моё решение", "checkmark.seal")
    ]

    var body: some View {
        let p = theme.palette(for: scheme)

        ZStack {
            M3Backdrop()

            VStack(spacing: 0) {
                header(p)

                if messages.isEmpty && streamingText.isEmpty {
                    emptyState(p)
                } else {
                    chatScroll(p)
                }

                inputBar(p)
            }
        }
        .onAppear {
            _ = ensureThread()
        }
        .onDisappear {
            currentTask?.cancel()
        }
        .sheet(isPresented: $showSettings) {
            AISettingsView()
                .environmentObject(theme)
        }
    }

    // MARK: - Header

    private func header(_ p: M3Palette) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 16, style: .continuous)
                    .fill(p.primaryContainer)
                    .frame(width: 44, height: 44)
                Image(systemName: "sparkles")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(p.onPrimaryContainer)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("AI-помощник")
                    .font(.system(.title3, design: .rounded).weight(.black))
                    .foregroundStyle(p.onSurface)
                Text(statusText)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .lineLimit(1)
            }

            Spacer()

            Menu {
                Button {
                    newChat()
                } label: {
                    Label("Новый чат", systemImage: "square.and.pencil")
                }

                if !threads.isEmpty {
                    Menu {
                        ForEach(threads) { thread in
                            Button {
                                switchThread(thread)
                            } label: {
                                if thread.id == activeThreadID {
                                    Label(thread.title, systemImage: "checkmark")
                                } else {
                                    Text(thread.title)
                                }
                            }
                        }
                    } label: {
                        Label("История чатов", systemImage: "clock.arrow.circlepath")
                    }
                }

                Button {
                    showSettings = true
                } label: {
                    Label("Настройки AI", systemImage: "gearshape")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(p.onSurfaceVariant)
                    .frame(width: 40, height: 40)
                    .background(p.surfaceContainerHigh)
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    private var statusText: String {
        if demoMode || !KeychainStore.hasKey {
            return "демо-режим · без ключа"
        }
        return "\(model) · ключ на месте"
    }

    // MARK: - Empty state

    private func emptyState(_ p: M3Palette) -> some View {
        ScrollView {
            VStack(spacing: 22) {
                Spacer(minLength: 30)

                ZStack {
                    Circle()
                        .fill(p.primaryContainer)
                        .frame(width: 88, height: 88)
                    Image(systemName: "sparkles")
                        .font(.system(size: 38, weight: .bold))
                        .foregroundStyle(p.onPrimaryContainer)
                }

                VStack(spacing: 7) {
                    Text("о чём подумаем?")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(p.onSurface)
                    Text("объясню тему, соберу план, сделаю квиз или проверю решение. без воды.")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(p.onSurfaceVariant)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                }

                if !demoMode && !KeychainStore.hasKey {
                    M3Card(padding: 16, tone: .primary) {
                        HStack(spacing: 12) {
                            Image(systemName: "key.fill")
                                .foregroundStyle(p.onPrimaryContainer)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("нужен ключ OpenAI")
                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                    .foregroundStyle(p.onPrimaryContainer)
                                Text("добавь его в настройках AI или включи демо-режим.")
                                    .font(.system(.caption, design: .rounded))
                                    .foregroundStyle(p.onPrimaryContainer.opacity(0.75))
                            }
                            Spacer(minLength: 0)
                            Button("добавить") {
                                showSettings = true
                            }
                            .font(.system(.caption, design: .rounded).weight(.bold))
                            .foregroundStyle(p.onPrimaryContainer)
                        }
                    }
                    .padding(.horizontal, 18)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("с чего начать")
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onSurfaceVariant)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        ForEach(prompts.indices, id: \.self) { index in
                            let prompt = prompts[index]
                            Button {
                                send(prompt.0)
                            } label: {
                                HStack(spacing: 9) {
                                    Image(systemName: prompt.1)
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(p.primary)
                                    Text(prompt.0)
                                        .font(.system(.caption, design: .rounded).weight(.semibold))
                                        .foregroundStyle(p.onSurface)
                                        .multilineTextAlignment(.leading)
                                    Spacer(minLength: 0)
                                }
                                .padding(12)
                                .frame(minHeight: 62, alignment: .topLeading)
                                .background(p.surfaceContainer)
                                .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 20, style: .continuous))
                                .overlay {
                                    if !theme.isPlain {
                                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                                            .stroke(p.outlineVariant.opacity(0.35), lineWidth: 1)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 18)

                Spacer(minLength: 30)
            }
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - Chat

    private func chatScroll(_ p: M3Palette) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(messages) { message in
                        bubble(message.role, text: message.content, p: p, streaming: false)
                            .id(message.id)
                    }

                    if !streamingText.isEmpty {
                        bubble("assistant", text: streamingText, p: p, streaming: true)
                    }

                    if let errorText {
                        errorCard(errorText, p: p)
                    }

                    Color.clear
                        .frame(height: 1)
                        .id("bottom")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: messages.count) { _, _ in
                scrollToBottom(proxy)
            }
            .onChange(of: streamingText) { _, _ in
                scrollToBottom(proxy)
            }
            .onAppear {
                scrollToBottom(proxy, animated: false)
            }
        }
    }

    private func bubble(_ role: String, text: String, p: M3Palette, streaming: Bool) -> some View {
        let isUser = role == "user"
        return HStack(alignment: .bottom, spacing: 8) {
            if isUser { Spacer(minLength: 44) }

            if !isUser {
                Image(systemName: "sparkles")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(p.onPrimaryContainer)
                    .frame(width: 26, height: 26)
                    .background(p.primaryContainer)
                    .clipShape(Circle())
            }

            VStack(alignment: .leading, spacing: 6) {
                if isUser {
                    Text(text)
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(p.onPrimary)
                        .textSelection(.enabled)
                } else {
                    MarkdownText(text: text)
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(p.onSurface)
                        .textSelection(.enabled)
                    if streaming {
                        ProgressView()
                            .controlSize(.small)
                            .tint(p.primary)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(isUser ? p.primary : p.surfaceContainer)
            .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 12 : 20, style: .continuous))
            .overlay {
                if !isUser && !theme.isPlain {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(p.outlineVariant.opacity(0.35), lineWidth: 1)
                }
            }
            .contextMenu {
                Button {
                    UIPasteboard.general.string = text
                    Haptics.success()
                } label: {
                    Label("Скопировать", systemImage: "doc.on.doc")
                }
            }

            if !isUser { Spacer(minLength: 44) }
        }
    }

    private func errorCard(_ message: String, p: M3Palette) -> some View {
        M3Card(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Label("не получилось", systemImage: "exclamationmark.triangle.fill")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(p.error)
                Text(message)
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    M3Button("Повторить", icon: "arrow.clockwise", kind: .tonal) {
                        retryLast()
                    }
                    M3Button("Настройки", icon: "gearshape", kind: .outline) {
                        showSettings = true
                    }
                }
            }
        }
    }

    // MARK: - Input

    private func inputBar(_ p: M3Palette) -> some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(p.outlineVariant.opacity(0.35))
                .frame(height: 1)

            HStack(alignment: .bottom, spacing: 10) {
                TextField("спроси про учёбу…", text: $input, axis: .vertical)
                    .lineLimit(1...5)
                    .textInputAutocapitalization(.sentences)
                    .font(.system(.subheadline, design: .rounded))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(p.surfaceContainerHigh)
                    .foregroundStyle(p.onSurface)
                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 22, style: .continuous))
                    .onSubmit {
                        if !isSending { send(input) }
                    }

                Button {
                    if isSending {
                        currentTask?.cancel()
                        currentTask = nil
                        isSending = false
                    } else {
                        send(input)
                    }
                } label: {
                    Image(systemName: isSending ? "stop.fill" : "arrow.up")
                        .font(.system(size: 16, weight: .black))
                        .foregroundStyle(p.onPrimary)
                        .frame(width: 44, height: 44)
                        .background(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSending ? p.outline : p.primary)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSending)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(p.surface)
        }
    }

    // MARK: - Logic

    private var messages: [ChatMessage] {
        guard let activeThreadID else { return [] }
        return allMessages.filter { $0.threadID == activeThreadID }
    }

    @discardableResult
    private func ensureThread() -> UUID {
        if let activeThreadID, threads.contains(where: { $0.id == activeThreadID }) {
            return activeThreadID
        }
        if let first = threads.first {
            activeThreadID = first.id
            return first.id
        }
        let thread = ChatThread(title: "Новый чат")
        context.insert(thread)
        try? context.save()
        activeThreadID = thread.id
        return thread.id
    }

    private func send(_ raw: String) {
        let prompt = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, !isSending else { return }

        let threadID = ensureThread()
        lastPrompt = prompt
        input = ""
        errorText = nil
        streamingText = ""

        let historyMessages = messages
        let userMessage = ChatMessage(threadID: threadID, role: "user", content: prompt)
        context.insert(userMessage)
        if let thread = threads.first(where: { $0.id == threadID }) {
            thread.updatedAt = .now
            if thread.title == "Новый чат" {
                thread.title = String(prompt.prefix(34))
            }
        }
        try? context.save()

        isSending = true
        let key = KeychainStore.read() ?? ""
        let useDemo = demoMode || key.isEmpty
        let history = (historyMessages + [userMessage])
            .suffix(12)
            .map { AIMessage(role: $0.role, content: $0.content) }
        let selectedModel = model

        currentTask = Task { @MainActor in
            do {
                if useDemo {
                    try await OpenAIService.shared.demoStream(prompt: prompt) { chunk in
                        streamingText += chunk
                    }
                } else {
                    var request = [AIMessage(role: "system", content: OpenAIService.systemPrompt)]
                    request.append(contentsOf: history)
                    try await OpenAIService.shared.stream(
                        messages: request,
                        apiKey: key,
                        model: selectedModel
                    ) { chunk in
                        streamingText += chunk
                    }
                }

                let final = streamingText.trimmingCharacters(in: .whitespacesAndNewlines)
                if !final.isEmpty {
                    context.insert(ChatMessage(threadID: threadID, role: "assistant", content: final))
                    try? context.save()
                }
                streamingText = ""
                errorText = nil
            } catch is CancellationError {
                streamingText = ""
            } catch {
                streamingText = ""
                errorText = error.localizedDescription
            }

            isSending = false
            currentTask = nil
        }
    }

    private func retryLast() {
        guard !lastPrompt.isEmpty, !isSending else { return }
        errorText = nil
        send(lastPrompt)
    }

    private func newChat() {
        guard !isSending else { return }

        if let activeThreadID,
           messages.isEmpty,
           threads.contains(where: { $0.id == activeThreadID }) {
            Haptics.impact(.light)
            return
        }

        let thread = ChatThread(title: "Новый чат")
        context.insert(thread)
        try? context.save()
        activeThreadID = thread.id
        streamingText = ""
        errorText = nil
        lastPrompt = ""
        Haptics.impact(.light)
    }

    private func switchThread(_ thread: ChatThread) {
        guard !isSending, thread.id != activeThreadID else { return }
        activeThreadID = thread.id
        streamingText = ""
        errorText = nil
        lastPrompt = ""
        Haptics.selection()
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy, animated: Bool = true) {
        let action = {
            proxy.scrollTo("bottom", anchor: .bottom)
        }
        if animated {
            withAnimation(.easeOut(duration: 0.2)) { action() }
        } else {
            action()
        }
    }
}
