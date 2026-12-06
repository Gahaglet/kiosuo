//
//  Theme.swift
//  Kiosuo
//
//  A small Material You 3 design system for SwiftUI: tonal palettes,
//  big rounded surfaces, pill buttons, and a one-tap "remove style" mode.
//

import SwiftUI
import UIKit

// MARK: - Color helpers

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)

        let r, g, b, a: Double
        switch cleaned.count {
        case 6:
            r = Double((value >> 16) & 0xFF) / 255
            g = Double((value >> 8) & 0xFF) / 255
            b = Double(value & 0xFF) / 255
            a = 1
        case 8:
            r = Double((value >> 24) & 0xFF) / 255
            g = Double((value >> 16) & 0xFF) / 255
            b = Double((value >> 8) & 0xFF) / 255
            a = Double(value & 0xFF) / 255
        default:
            r = 1
            g = 0.44
            b = 0.71
            a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    static let kiosuoPink = Color(hex: "#FF6FB5")
}

// MARK: - Material You 3 palette

struct M3Palette {
    let seedHex: String
    let isDark: Bool

    let primary: Color
    let onPrimary: Color
    let primaryContainer: Color
    let onPrimaryContainer: Color

    let secondary: Color
    let secondaryContainer: Color
    let onSecondaryContainer: Color

    let tertiary: Color
    let tertiaryContainer: Color
    let onTertiaryContainer: Color

    let surface: Color
    let surfaceContainerLow: Color
    let surfaceContainer: Color
    let surfaceContainerHigh: Color
    let surfaceContainerHighest: Color
    let onSurface: Color
    let onSurfaceVariant: Color

    let outline: Color
    let outlineVariant: Color

    let error: Color
    let onError: Color
    let errorContainer: Color
    let onErrorContainer: Color

    init(seedHex: String, isDark: Bool) {
        self.seedHex = seedHex
        self.isDark = isDark

        let hsb = Self.hsb(from: seedHex)
        let hue = hsb.h
        let sat = max(0.35, hsb.s)

        func t(_ h: Double, _ s: Double, _ tone: Double) -> Color {
            Self.tone(hue: h, saturation: s, tone: tone)
        }

        primary = t(hue, min(0.88, sat), isDark ? 78 : 42)
        onPrimary = t(hue, 0.12, isDark ? 16 : 100)
        primaryContainer = t(hue, 0.55, isDark ? 30 : 90)
        onPrimaryContainer = t(hue, 0.62, isDark ? 92 : 12)

        secondary = t(hue + 0.07, 0.38, isDark ? 80 : 40)
        secondaryContainer = t(hue + 0.07, 0.32, isDark ? 30 : 90)
        onSecondaryContainer = t(hue + 0.07, 0.42, isDark ? 92 : 12)

        tertiary = t(hue + 0.16, 0.45, isDark ? 80 : 42)
        tertiaryContainer = t(hue + 0.16, 0.35, isDark ? 30 : 90)
        onTertiaryContainer = t(hue + 0.16, 0.42, isDark ? 92 : 12)

        surface = t(hue, 0.06, isDark ? 6 : 98)
        surfaceContainerLow = t(hue, 0.06, isDark ? 10 : 96)
        surfaceContainer = t(hue, 0.07, isDark ? 13 : 94)
        surfaceContainerHigh = t(hue, 0.08, isDark ? 17 : 92)
        surfaceContainerHighest = t(hue, 0.09, isDark ? 21 : 90)
        onSurface = t(hue, 0.05, isDark ? 92 : 10)
        onSurfaceVariant = t(hue, 0.08, isDark ? 80 : 30)

        outline = t(hue, 0.10, isDark ? 60 : 50)
        outlineVariant = t(hue, 0.10, isDark ? 30 : 80)

        error = Color(hex: isDark ? "#FFB4AB" : "#BA1A1A")
        onError = Color(hex: isDark ? "#690005" : "#FFFFFF")
        errorContainer = Color(hex: isDark ? "#93000A" : "#FFDAD6")
        onErrorContainer = Color(hex: isDark ? "#FFDAD6" : "#410002")
    }

    /// Palette used when the person taps "снять стиль". It keeps every
    /// component readable but swaps all tonal colors for system colors.
    init(plainWith isDark: Bool) {
        self.seedHex = "#FF6FB5"
        self.isDark = isDark

        primary = Color.accentColor
        onPrimary = .white
        primaryContainer = Color.accentColor.opacity(0.14)
        onPrimaryContainer = Color(uiColor: .label)

        secondary = Color(uiColor: .secondaryLabel)
        secondaryContainer = Color.accentColor.opacity(0.14)
        onSecondaryContainer = Color.accentColor

        tertiary = Color(uiColor: .systemBlue)
        tertiaryContainer = Color(uiColor: .tertiarySystemFill)
        onTertiaryContainer = Color(uiColor: .label)

        surface = Color(uiColor: .systemBackground)
        surfaceContainerLow = Color(uiColor: .secondarySystemBackground)
        surfaceContainer = Color(uiColor: .secondarySystemBackground)
        surfaceContainerHigh = Color(uiColor: .tertiarySystemBackground)
        surfaceContainerHighest = Color(uiColor: .tertiarySystemBackground)
        onSurface = Color(uiColor: .label)
        onSurfaceVariant = Color(uiColor: .secondaryLabel)

        outline = Color(uiColor: .separator)
        outlineVariant = Color(uiColor: .separator).opacity(0.5)

        error = Color(uiColor: .systemRed)
        onError = .white
        errorContainer = Color(uiColor: .systemRed).opacity(0.14)
        onErrorContainer = Color(uiColor: .label)
    }

    static func hsb(from hex: String) -> (h: Double, s: Double, b: Double) {
        let ui = UIColor(Color(hex: hex))
        var h: CGFloat = 0
        var s: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        ui.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return (Double(h), Double(s), Double(b))
    }

    static func tone(hue: Double, saturation: Double, tone: Double) -> Color {
        let wrapped = hue.truncatingRemainder(dividingBy: 1)
        let h = wrapped < 0 ? wrapped + 1 : wrapped
        let b = max(0.02, min(1, tone / 100))
        let s = max(0, min(1, saturation))
        return Color(hue: h, saturation: s, brightness: b)
    }

    func gradeColor(_ value: Int) -> Color {
        switch value {
        case 5:
            return Color(hex: isDark ? "#8BE6B0" : "#1D7A4C")
        case 4:
            return Color(hex: isDark ? "#9FD2FF" : "#1565A8")
        case 3:
            return Color(hex: isDark ? "#FFE08A" : "#8A6200")
        case 2:
            return Color(hex: isDark ? "#FFC08A" : "#9A4A00")
        default:
            return error
        }
    }
}

// MARK: - Theme manager

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "Система"
        case .light: return "Светлая"
        case .dark: return "Тёмная"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

struct AccentOption: Identifiable, Hashable {
    let name: String
    let hex: String
    var id: String { hex }
}

final class ThemeManager: ObservableObject {
    private enum Keys {
        static let seed = "kiosuo.seedHex"
        static let plain = "kiosuo.plainMode"
        static let appearance = "kiosuo.appearance"
    }

    static let accents: [AccentOption] = [
        AccentOption(name: "Розовый", hex: "#FF6FB5"),
        AccentOption(name: "Лаванда", hex: "#B388FF"),
        AccentOption(name: "Мята", hex: "#64F0C8"),
        AccentOption(name: "Персик", hex: "#FFB38A"),
        AccentOption(name: "Небо", hex: "#7FB8FF"),
        AccentOption(name: "Лимон", hex: "#FFD86B")
    ]

    @Published var seedHex: String {
        didSet { UserDefaults.standard.set(seedHex, forKey: Keys.seed) }
    }

    @Published var isPlain: Bool {
        didSet { UserDefaults.standard.set(isPlain, forKey: Keys.plain) }
    }

    @Published var appearance: AppearanceMode {
        didSet { UserDefaults.standard.set(appearance.rawValue, forKey: Keys.appearance) }
    }

    @Published var toast: String?

    init() {
        let defaults = UserDefaults.standard
        seedHex = defaults.string(forKey: Keys.seed) ?? "#FF6FB5"
        isPlain = defaults.bool(forKey: Keys.plain)
        appearance = AppearanceMode(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system

        #if DEBUG
        if SmokeSupport.wantsPlainStyle {
            isPlain = true
        }
        if SmokeSupport.wantsDarkAppearance {
            appearance = .dark
        }
        #endif
    }

    var colorScheme: ColorScheme? { appearance.colorScheme }

    var accentColor: Color { Color(hex: seedHex) }

    func palette(for scheme: ColorScheme) -> M3Palette {
        if isPlain {
            return M3Palette(plainWith: scheme == .dark)
        }
        return M3Palette(seedHex: seedHex, isDark: scheme == .dark)
    }

    func toggleStyle() {
        let next = !isPlain
        withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
            isPlain = next
        }
        Haptics.impact(next ? .light : .medium)
        let message = next
            ? "Стиль снят — теперь всё по-системному"
            : "Material You 3 вернулся"
        toast = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { [weak self] in
            guard let self, self.toast == message else { return }
            withAnimation(.easeOut(duration: 0.2)) { self.toast = nil }
        }
    }

    func setAccent(_ hex: String) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            seedHex = hex
        }
        Haptics.selection()
    }
}

// MARK: - Haptics

enum Haptics {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }

    static func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}

// MARK: - Formatting

enum Fmt {
    static let day: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "d MMM"
        return f
    }()

    static let weekday: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "EEE"
        return f
    }()

    static let fullDay: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "d MMMM, EEEE"
        return f
    }()

    static let time: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "HH:mm"
        return f
    }()

    static let month: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "LLLL"
        return f
    }()
}

extension Date {
    var startOfDay: Date { Calendar.current.startOfDay(for: self) }

    var isToday: Bool { Calendar.current.isDateInToday(self) }

    var isTomorrow: Bool { Calendar.current.isDateInTomorrow(self) }

    var isYesterday: Bool { Calendar.current.isDateInYesterday(self) }

    var isPast: Bool { self < Date() }

    var dayLabel: String {
        if isToday { return "сегодня" }
        if isTomorrow { return "завтра" }
        if isYesterday { return "вчера" }
        return Fmt.day.string(from: self)
    }
}

// MARK: - Ambient background

struct M3Backdrop: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = theme.palette(for: scheme)
        ZStack {
            p.surface.ignoresSafeArea()

            if !theme.isPlain {
                Circle()
                    .fill(p.primary.opacity(0.20))
                    .frame(width: 340, height: 340)
                    .blur(radius: 90)
                    .offset(x: -150, y: -300)

                Circle()
                    .fill(p.tertiary.opacity(0.16))
                    .frame(width: 300, height: 300)
                    .blur(radius: 100)
                    .offset(x: 170, y: 320)

                Circle()
                    .fill(p.secondary.opacity(0.10))
                    .frame(width: 220, height: 220)
                    .blur(radius: 80)
                    .offset(x: 140, y: -120)
            }
        }
    }
}

// MARK: - Cards and buttons

struct M3Card<Content: View>: View {
    enum Tone {
        case container
        case high
        case primary
        case tertiary
    }

    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme

    let padding: CGFloat
    let tone: Tone
    let content: Content

    init(padding: CGFloat = 18, tone: Tone = .container, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.tone = tone
        self.content = content()
    }

    var body: some View {
        let p = theme.palette(for: scheme)
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background(p))
            .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 28, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 28, style: .continuous)
                    .stroke(theme.isPlain ? Color.clear : p.outlineVariant.opacity(0.35), lineWidth: 1)
            }
    }

    private func background(_ p: M3Palette) -> Color {
        switch tone {
        case .container: return p.surfaceContainer
        case .high: return p.surfaceContainerHigh
        case .primary: return p.primaryContainer
        case .tertiary: return p.tertiaryContainer
        }
    }
}

struct M3Button: View {
    enum Kind: Equatable {
        case filled
        case tonal
        case outline
        case text
    }

    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme

    let title: String
    var icon: String?
    var kind: Kind
    var action: () -> Void

    init(_ title: String, icon: String? = nil, kind: Kind = .filled, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.kind = kind
        self.action = action
    }

    var body: some View {
        let p = theme.palette(for: scheme)
        Button {
            Haptics.impact(.light)
            action()
        } label: {
            HStack(spacing: 8) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                }
                Text(title)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .frame(maxWidth: kind == .text ? nil : .infinity)
            .background(background(p))
            .foregroundStyle(foreground(p))
            .clipShape(Capsule())
            .overlay {
                if kind == .outline && !theme.isPlain {
                    Capsule().stroke(p.outline.opacity(0.7), lineWidth: 1)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func background(_ p: M3Palette) -> Color {
        switch kind {
        case .filled: return p.primary
        case .tonal: return p.secondaryContainer
        case .outline, .text: return .clear
        }
    }

    private func foreground(_ p: M3Palette) -> Color {
        switch kind {
        case .filled: return p.onPrimary
        case .tonal: return p.onSecondaryContainer
        case .outline: return p.primary
        case .text: return p.primary
        }
    }
}

struct M3Chip: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme

    let title: String
    var icon: String?
    var selected: Bool
    var action: (() -> Void)?

    init(_ title: String, icon: String? = nil, selected: Bool = false, action: (() -> Void)? = nil) {
        self.title = title
        self.icon = icon
        self.selected = selected
        self.action = action
    }

    var body: some View {
        let p = theme.palette(for: scheme)
        let label = HStack(spacing: 6) {
            if let icon {
                Image(systemName: icon).font(.system(size: 12, weight: .semibold))
            }
            Text(title).font(.system(.caption, design: .rounded).weight(.semibold))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(chipBackground(p))
        .foregroundStyle(chipForeground(p))
        .clipShape(Capsule())

        if let action {
            Button {
                Haptics.selection()
                action()
            } label: { label }
            .buttonStyle(.plain)
        } else {
            label
        }
    }

    private func chipBackground(_ p: M3Palette) -> Color {
        selected ? p.secondaryContainer : p.surfaceContainerHigh
    }

    private func chipForeground(_ p: M3Palette) -> Color {
        selected ? p.onSecondaryContainer : p.onSurfaceVariant
    }
}

struct SectionHeader: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme

    let title: String
    var subtitle: String?
    var actionTitle: String?
    var action: (() -> Void)?

    init(_ title: String, subtitle: String? = nil, actionTitle: String? = nil, action: (() -> Void)? = nil) {
        self.title = title
        self.subtitle = subtitle
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        let p = theme.palette(for: scheme)
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(p.onSurfaceVariant)
                }
            }
            Spacer()
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.system(.caption, design: .rounded).weight(.semibold))
                    .foregroundStyle(theme.isPlain ? Color.accentColor : p.primary)
            }
        }
    }
}

struct ProgressRing: View {
    var progress: Double
    var lineWidth: CGFloat = 14
    var colors: [Color]

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.08), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, progress)))
                .stroke(
                    AngularGradient(colors: colors, center: .center),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.4), value: progress)
        }
    }
}

// MARK: - Markdown

struct MarkdownText: View {
    let text: String

    var body: some View {
        if let attributed = try? AttributedString(
            markdown: text,
            options: AttributedString.MarkdownParsingOptions(
                interpretedSyntax: .full,
                failurePolicy: .returnPartiallyParsedIfPossible
            )
        ) {
            Text(attributed)
        } else {
            Text(text)
        }
    }
}

// MARK: - Toast

struct StyleToast: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme

    let message: String

    var body: some View {
        let p = theme.palette(for: scheme)
        HStack(spacing: 12) {
            Image(systemName: theme.isPlain ? "paintbrush.slash.fill" : "paintbrush.pointed.fill")
                .foregroundStyle(theme.isPlain ? p.onSurface : p.onPrimaryContainer)
            Text(message)
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(theme.isPlain ? p.onSurface : p.onPrimaryContainer)
            Spacer(minLength: 4)
            if theme.isPlain {
                Button("Вернуть") {
                    theme.toggleStyle()
                }
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(theme.isPlain ? p.primary : p.onPrimaryContainer)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(theme.isPlain ? Color(uiColor: .secondarySystemBackground) : p.primaryContainer)
        .clipShape(Capsule())
        .shadow(color: .black.opacity(0.12), radius: 18, y: 8)
        .padding(.horizontal, 20)
    }
}
