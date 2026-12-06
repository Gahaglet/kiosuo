//
//  FocusView.swift
//  Kiosuo
//

import SwiftUI
import SwiftData
import Combine
import UIKit

struct FocusView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    @Query(sort: \StudySession.date, order: .reverse) private var sessions: [StudySession]

    @State private var selectedMinutes = 25
    @State private var remaining = 25 * 60
    @State private var isRunning = false
    @State private var endDate: Date?
    @State private var showCelebration = false

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let presets = [5, 15, 25, 45]

    var body: some View {
        let p = theme.palette(for: scheme)

        ZStack {
            M3Backdrop()

            ScrollView {
                VStack(spacing: 20) {
                    header(p)
                    ring(p)
                    controls(p)
                    presets(p)
                    stats(p)
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .scrollIndicators(.hidden)

            if showCelebration {
                celebration(p)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    .zIndex(2)
            }
        }
        .onReceive(timer) { _ in
            tick()
        }
        .onChange(of: isRunning) { _, running in
            UIApplication.shared.isIdleTimerDisabled = running
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                tick()
            }
        }
        .onDisappear {
            isRunning = false
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    // MARK: - Header

    private func header(_ p: M3Palette) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("Фокус")
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .foregroundStyle(p.onSurface)
                Text(isRunning ? "не отвлекайся, ты в потоке" : "25 минут — и есть результат")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
            }
            Spacer()
            Button {
                Haptics.impact(.light)
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .black))
                    .foregroundStyle(p.onSurfaceVariant)
                    .frame(width: 38, height: 38)
                    .background(p.surfaceContainerHigh)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Ring

    private func ring(_ p: M3Palette) -> some View {
        let total = Double(selectedMinutes * 60)
        let progress = total > 0 ? 1 - Double(remaining) / total : 0
        let label = selectedMinutes == 5 ? "перерыв" : "фокус"

        return ZStack {
            Circle()
                .fill(p.surfaceContainer)
                .frame(width: 286, height: 286)
                .overlay {
                    Circle()
                        .stroke(p.outlineVariant.opacity(0.35), lineWidth: 1)
                }

            ProgressRing(
                progress: progress,
                lineWidth: 16,
                colors: [p.primary, p.tertiary, p.secondary]
            )
            .frame(width: 236, height: 236)

            VStack(spacing: 5) {
                Text(timeText)
                    .font(.system(size: 54, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(p.onSurface)
                    .contentTransition(.numericText())
                Text(label)
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .tracking(3)
                    .foregroundStyle(p.onSurfaceVariant)
                Text("\(selectedMinutes) мин")
                    .font(.system(.caption2, design: .rounded).weight(.semibold))
                    .foregroundStyle(p.onSurfaceVariant.opacity(0.7))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
    }

    // MARK: - Controls

    private func controls(_ p: M3Palette) -> some View {
        HStack(spacing: 10) {
            Button {
                reset()
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(p.onSurfaceVariant)
                    .frame(width: 50, height: 50)
                    .background(p.surfaceContainerHigh)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)

            M3Button(isRunning ? "Пауза" : "Старт", icon: isRunning ? "pause.fill" : "play.fill") {
                toggle()
            }

            Button {
                Haptics.selection()
                withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                    selectedMinutes = 5
                    remaining = 5 * 60
                    isRunning = false
                    endDate = nil
                }
            } label: {
                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(p.onSurfaceVariant)
                    .frame(width: 50, height: 50)
                    .background(p.surfaceContainerHigh)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Presets

    private func presets(_ p: M3Palette) -> some View {
        HStack(spacing: 8) {
            ForEach(presets, id: \.self) { minutes in
                M3Chip(
                    "\(minutes) мин",
                    icon: minutes == 5 ? "cup.and.saucer" : "timer",
                    selected: selectedMinutes == minutes
                ) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                        selectedMinutes = minutes
                        remaining = minutes * 60
                        isRunning = false
                        endDate = nil
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Stats

    private func stats(_ p: M3Palette) -> some View {
        M3Card(padding: 16) {
            HStack(spacing: 0) {
                statTile("\(todayMinutes)", "сегодня, мин", p)
                statTile("\(sessions.count)", "сессий", p)
                statTile("\(weekMinutes)", "за неделю", p)
            }
        }
    }

    private func statTile(_ value: String, _ title: String, _ p: M3Palette) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundStyle(p.onSurface)
            Text(title)
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .foregroundStyle(p.onSurfaceVariant)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Celebration

    private func celebration(_ p: M3Palette) -> some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation { showCelebration = false }
                }

            M3Card(padding: 24) {
                VStack(spacing: 14) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 52, weight: .bold))
                        .foregroundStyle(p.primary)
                        .symbolEffect(.bounce, value: showCelebration)

                    Text("готово!")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(p.onSurface)

                    Text("\(selectedMinutes) минут фокуса в копилке. сделай паузу на 5 минут.")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(p.onSurfaceVariant)
                        .multilineTextAlignment(.center)

                    M3Button("Ещё подход", icon: "arrow.clockwise") {
                        withAnimation {
                            showCelebration = false
                        }
                        reset()
                    }
                }
            }
            .padding(.horizontal, 34)
        }
    }

    // MARK: - Timer logic

    private var timeText: String {
        String(format: "%02d:%02d", remaining / 60, remaining % 60)
    }

    private var todayMinutes: Int {
        sessions.filter { $0.date.isToday }.reduce(0) { $0 + $1.minutes }
    }

    private var weekMinutes: Int {
        let calendar = Calendar.current
        return sessions
            .filter { session in
                guard let days = calendar.dateComponents([.day], from: session.date, to: .now).day else { return false }
                return days >= 0 && days < 7
            }
            .reduce(0) { $0 + $1.minutes }
    }

    private func toggle() {
        if isRunning {
            isRunning = false
            endDate = nil
            Haptics.impact(.light)
        } else {
            if remaining <= 0 {
                remaining = selectedMinutes * 60
            }
            endDate = Date().addingTimeInterval(Double(remaining))
            isRunning = true
            Haptics.impact(.medium)
        }
    }

    private func reset() {
        isRunning = false
        endDate = nil
        remaining = selectedMinutes * 60
        Haptics.selection()
    }

    private func tick() {
        guard isRunning, let endDate else { return }
        let newRemaining = max(0, Int(endDate.timeIntervalSinceNow.rounded()))
        if newRemaining != remaining {
            remaining = newRemaining
        }
        if newRemaining <= 0 {
            complete()
        }
    }

    private func complete() {
        isRunning = false
        endDate = nil
        remaining = 0

        let session = StudySession(
            minutes: selectedMinutes,
            label: selectedMinutes == 5 ? "Перерыв" : "Фокус"
        )
        context.insert(session)
        try? context.save()

        Haptics.success()
        NotificationService.scheduleFocusDone(minutes: selectedMinutes)
        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
            showCelebration = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            remaining = selectedMinutes * 60
        }
    }
}
