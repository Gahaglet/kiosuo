//
//  FlashcardsView.swift
//  Kiosuo
//

import SwiftUI
import SwiftData

struct FlashcardsView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Deck.createdAt) private var decks: [Deck]
    @Query(sort: \Flashcard.dueDate) private var cards: [Flashcard]

    @State private var showAddDeck = false
    @State private var selectedDeck: Deck?

    private var dueCount: Int {
        cards.filter { $0.dueDate <= .now }.count
    }

    var body: some View {
        let p = theme.palette(for: scheme)

        NavigationStack {
            ZStack {
                M3Backdrop()

                ScrollView {
                    VStack(spacing: 16) {
                        stats(p)
                        deckList(p)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("Карточки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Готово") { dismiss() }
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(theme.isPlain ? Color.accentColor : p.primary)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showAddDeck = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(theme.isPlain ? Color.accentColor : p.primary)
                    }
                }
            }
            .toolbarBackground(p.surface.opacity(0.95), for: .navigationBar)
            .sheet(isPresented: $showAddDeck) {
                AddDeckView()
                    .environmentObject(theme)
            }
            .sheet(item: $selectedDeck) { deck in
                DeckDetailView(deck: deck)
                    .environmentObject(theme)
            }
        }
    }

    private func stats(_ p: M3Palette) -> some View {
        M3Card(padding: 18, tone: .primary) {
            HStack(spacing: 0) {
                statTile("\(dueCount)", "к повторению", p)
                statTile("\(cards.count)", "всего карточек", p)
                statTile("\(decks.count)", "колод", p)
            }
        }
    }

    private func statTile(_ value: String, _ title: String, _ p: M3Palette) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 28, weight: .black, design: .rounded))
                .foregroundStyle(p.onPrimaryContainer)
            Text(title)
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .foregroundStyle(p.onPrimaryContainer.opacity(0.65))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private func deckList(_ p: M3Palette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("колоды", subtitle: decks.isEmpty ? "пока пусто" : "\(decks.count) шт.")

            if decks.isEmpty {
                M3Card(padding: 20) {
                    VStack(spacing: 10) {
                        Image(systemName: "rectangle.stack")
                            .font(.system(size: 32, weight: .semibold))
                            .foregroundStyle(p.primary)
                        Text("создай первую колоду")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(p.onSurface)
                        Text("вопрос с одной стороны, ответ — с другой.")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(p.onSurfaceVariant)
                        M3Button("Новая колода", icon: "plus") {
                            showAddDeck = true
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            } else {
                VStack(spacing: 8) {
                    ForEach(decks) { deck in
                        deckRow(deck, p: p)
                    }
                }
            }
        }
    }

    private func deckRow(_ deck: Deck, p: M3Palette) -> some View {
        let deckCards = cards.filter { $0.deckID == deck.id }
        let due = deckCards.filter { $0.dueDate <= .now }.count

        return Button {
            Haptics.impact(.light)
            selectedDeck = deck
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "rectangle.stack.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(p.primary)
                    .frame(width: 40, height: 40)
                    .background(p.primaryContainer)
                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 13, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(deck.name)
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onSurface)
                        .lineLimit(1)
                    Text("\(deckCards.count) карточек")
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(p.onSurfaceVariant)
                }

                Spacer(minLength: 0)

                if due > 0 {
                    Text("\(due)")
                        .font(.system(.caption, design: .rounded).weight(.black))
                        .foregroundStyle(p.onPrimary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(p.primary)
                        .clipShape(Capsule())
                } else {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(p.primary.opacity(0.7))
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(p.onSurfaceVariant.opacity(0.45))
            }
            .padding(12)
            .background(p.surfaceContainer)
            .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Deck detail

struct DeckDetailView: View {
    let deck: Deck

    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Flashcard.dueDate) private var allCards: [Flashcard]

    @State private var showAddCard = false
    @State private var editingCard: Flashcard?
    @State private var reviewCards: [Flashcard] = []
    @State private var showReview = false
    @State private var showDeleteDeck = false

    private var cards: [Flashcard] {
        allCards.filter { $0.deckID == deck.id }
    }

    private var dueCards: [Flashcard] {
        cards.filter { $0.dueDate <= .now }
    }

    var body: some View {
        let p = theme.palette(for: scheme)

        NavigationStack {
            ZStack {
                M3Backdrop()

                ScrollView {
                    VStack(spacing: 16) {
                        hero(p)
                        reviewButton(p)
                        cardList(p)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle(deck.name)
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
                            showAddCard = true
                        } label: {
                            Label("Добавить карточку", systemImage: "plus")
                        }
                        Button(role: .destructive) {
                            showDeleteDeck = true
                        } label: {
                            Label("Удалить колоду", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(theme.isPlain ? Color.accentColor : p.primary)
                    }
                }
            }
            .toolbarBackground(p.surface.opacity(0.95), for: .navigationBar)
            .sheet(isPresented: $showAddCard) {
                CardEditorView(deck: deck)
                    .environmentObject(theme)
            }
            .sheet(item: $editingCard) { card in
                CardEditorView(deck: deck, card: card)
                    .environmentObject(theme)
            }
            .fullScreenCover(isPresented: $showReview) {
                ReviewView(deck: deck, cards: reviewCards)
                    .environmentObject(theme)
            }
            .alert("Удалить колоду?", isPresented: $showDeleteDeck) {
                Button("Удалить", role: .destructive) {
                    deleteDeck()
                }
                Button("Отмена", role: .cancel) {}
            } message: {
                Text("Все карточки «\(deck.name)» тоже исчезнут.")
            }
        }
    }

    private func hero(_ p: M3Palette) -> some View {
        M3Card(padding: 18, tone: .primary) {
            HStack(spacing: 14) {
                Image(systemName: "rectangle.stack.fill")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(p.onPrimaryContainer)
                    .frame(width: 54, height: 54)
                    .background(p.onPrimaryContainer.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 18, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(deck.name)
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundStyle(p.onPrimaryContainer)
                        .lineLimit(1)
                    Text("\(cards.count) карточек · \(dueCards.count) к повторению")
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(p.onPrimaryContainer.opacity(0.65))
                }
                Spacer()
            }
        }
    }

    private func reviewButton(_ p: M3Palette) -> some View {
        VStack(spacing: 8) {
            M3Button(
                dueCards.isEmpty ? "Повторить все" : "Тренировка · \(dueCards.count)",
                icon: "play.fill"
            ) {
                reviewCards = dueCards.isEmpty ? cards : dueCards
                if !reviewCards.isEmpty {
                    showReview = true
                }
            }
            .disabled(cards.isEmpty)
            .opacity(cards.isEmpty ? 0.5 : 1)

            Text(dueCards.isEmpty ? "на сегодня всё повторено. можно пройти колоду заново." : "карточки, у которых подошёл срок.")
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(p.onSurfaceVariant)
        }
    }

    private func cardList(_ p: M3Palette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("карточки", actionTitle: "добавить") {
                showAddCard = true
            }

            if cards.isEmpty {
                M3Card(padding: 18) {
                    VStack(spacing: 8) {
                        Text("в колоде пока пусто")
                            .font(.system(.subheadline, design: .rounded).weight(.bold))
                            .foregroundStyle(p.onSurface)
                        Text("добавь первую карточку: вопрос и ответ.")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(p.onSurfaceVariant)
                        M3Button("Добавить карточку", icon: "plus") {
                            showAddCard = true
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            } else {
                VStack(spacing: 8) {
                    ForEach(cards) { card in
                        Button {
                            editingCard = card
                        } label: {
                            cardRow(card, p: p)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button {
                                editingCard = card
                            } label: {
                                Label("Редактировать", systemImage: "pencil")
                            }
                            Button(role: .destructive) {
                                delete(card)
                            } label: {
                                Label("Удалить", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
    }

    private func cardRow(_ card: Flashcard, p: M3Palette) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "rectangle.portrait.on.rectangle.portrait")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(p.primary)
                .frame(width: 36, height: 36)
                .background(p.primaryContainer)
                .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 12, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(card.front)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(p.onSurface)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(card.back)
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(card.dueDate <= .now ? "к повторению" : "до \(Fmt.day.string(from: card.dueDate))")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .foregroundStyle(card.dueDate <= .now ? p.primary : p.onSurfaceVariant)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .background(p.surfaceContainer)
        .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 10 : 20, style: .continuous))
    }

    private func delete(_ card: Flashcard) {
        context.delete(card)
        try? context.save()
        Haptics.warning()
    }

    private func deleteDeck() {
        for card in cards {
            context.delete(card)
        }
        context.delete(deck)
        try? context.save()
        Haptics.warning()
        dismiss()
    }
}

// MARK: - Add deck

struct AddDeckView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""

    var body: some View {
        let p = theme.palette(for: scheme)

        NavigationStack {
            ZStack {
                M3Backdrop()

                VStack(spacing: 16) {
                    M3Card(padding: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("название колоды")
                                .font(.system(.caption, design: .rounded).weight(.bold))
                                .foregroundStyle(p.onSurfaceVariant)
                            TextField("например, Английский: слова", text: $name)
                                .textInputAutocapitalization(.sentences)
                                .font(.system(.body, design: .rounded).weight(.medium))
                                .padding(12)
                                .background(p.surfaceContainerHigh)
                                .foregroundStyle(p.onSurface)
                                .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 14, style: .continuous))
                        }
                    }

                    M3Button("Создать колоду", icon: "plus") {
                        save()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)

                    Spacer()
                }
                .padding(18)
            }
            .navigationTitle("Новая колода")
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

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        context.insert(Deck(name: trimmed))
        try? context.save()
        Haptics.success()
        dismiss()
    }
}

// MARK: - Card editor

struct CardEditorView: View {
    let deck: Deck
    let card: Flashcard?

    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var front: String
    @State private var back: String

    init(deck: Deck, card: Flashcard? = nil) {
        self.deck = deck
        self.card = card
        _front = State(initialValue: card?.front ?? "")
        _back = State(initialValue: card?.back ?? "")
    }

    var body: some View {
        let p = theme.palette(for: scheme)

        NavigationStack {
            ZStack {
                M3Backdrop()

                ScrollView {
                    VStack(spacing: 16) {
                        M3Card(padding: 16) {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("вопрос")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(p.onSurfaceVariant)
                                TextField("что нужно вспомнить?", text: $front, axis: .vertical)
                                    .lineLimit(2...6)
                                    .font(.system(.body, design: .rounded).weight(.medium))
                                    .padding(12)
                                    .background(p.surfaceContainerHigh)
                                    .foregroundStyle(p.onSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 14, style: .continuous))
                            }
                        }

                        M3Card(padding: 16) {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("ответ")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(p.onSurfaceVariant)
                                TextField("правильный ответ", text: $back, axis: .vertical)
                                    .lineLimit(2...8)
                                    .font(.system(.body, design: .rounded))
                                    .padding(12)
                                    .background(p.surfaceContainerHigh)
                                    .foregroundStyle(p.onSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 8 : 14, style: .continuous))
                            }
                        }

                        M3Button(card == nil ? "Добавить карточку" : "Сохранить", icon: "checkmark") {
                            save()
                        }

                        if card != nil {
                            M3Button("Удалить карточку", icon: "trash", kind: .outline) {
                                delete()
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle(card == nil ? "Новая карточка" : "Карточка")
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

    private func save() {
        let trimmedFront = front.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBack = back.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedFront.isEmpty, !trimmedBack.isEmpty else { return }

        if let card {
            card.front = trimmedFront
            card.back = trimmedBack
        } else {
            context.insert(Flashcard(deckID: deck.id, front: trimmedFront, back: trimmedBack))
        }
        try? context.save()
        Haptics.success()
        dismiss()
    }

    private func delete() {
        guard let card else { return }
        context.delete(card)
        try? context.save()
        Haptics.warning()
        dismiss()
    }
}

// MARK: - Review

struct ReviewView: View {
    let deck: Deck
    let cards: [Flashcard]

    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var index = 0
    @State private var flipped = false
    @State private var reviewed = 0
    @State private var finished = false

    var body: some View {
        let p = theme.palette(for: scheme)

        ZStack {
            M3Backdrop()

            VStack(spacing: 18) {
                header(p)

                if cards.isEmpty || finished {
                    summary(p)
                } else {
                    progress(p)
                    card(p)
                    actions(p)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 20)
        }
    }

    private func header(_ p: M3Palette) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(deck.name)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(p.onSurface)
                    .lineLimit(1)
                Text("повторение")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
            }
            Spacer()
            Button {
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

    private func progress(_ p: M3Palette) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text("\(index + 1) из \(cards.count)")
                    .font(.system(.caption, design: .rounded).weight(.semibold))
                    .foregroundStyle(p.onSurfaceVariant)
                Spacer()
                Text("\(reviewed) повторено")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(p.surfaceContainerHigh)
                    Capsule()
                        .fill(p.primary)
                        .frame(width: geo.size.width * CGFloat(index) / CGFloat(max(1, cards.count)))
                }
            }
            .frame(height: 5)
        }
    }

    private func card(_ p: M3Palette) -> some View {
        let current = cards[index]

        return Button {
            Haptics.impact(.light)
            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                flipped.toggle()
            }
        } label: {
            VStack(spacing: 16) {
                Text(flipped ? "ответ" : "вопрос")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .tracking(3)
                    .foregroundStyle(p.onSurfaceVariant)

                Text(flipped ? current.back : current.front)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(p.onSurface)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 8)

                Text(flipped ? "нажми, чтобы вернуться" : "нажми, чтобы увидеть ответ")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(p.onSurfaceVariant.opacity(0.7))
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 280)
            .padding(22)
            .background(p.surfaceContainer)
            .clipShape(RoundedRectangle(cornerRadius: theme.isPlain ? 12 : 30, style: .continuous))
            .overlay {
                if !theme.isPlain {
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(p.outlineVariant.opacity(0.35), lineWidth: 1)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func actions(_ p: M3Palette) -> some View {
        VStack(spacing: 10) {
            if flipped {
                HStack(spacing: 10) {
                    M3Button("Повторить", icon: "arrow.counterclockwise", kind: .outline) {
                        answer(known: false)
                    }
                    M3Button("Знаю", icon: "checkmark") {
                        answer(known: true)
                    }
                }
            } else {
                M3Button("Показать ответ", icon: "eye") {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                        flipped = true
                    }
                }
            }
        }
    }

    private func summary(_ p: M3Palette) -> some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: cards.isEmpty ? "tray" : "checkmark.seal.fill")
                .font(.system(size: 58, weight: .bold))
                .foregroundStyle(p.primary)
                .symbolEffect(.bounce, value: finished)
            Text(cards.isEmpty ? "нечего повторять" : "колода пройдена")
                .font(.system(size: 28, weight: .black, design: .rounded))
                .foregroundStyle(p.onSurface)
            Text(cards.isEmpty ? "на сегодня все карточки повторены. загляни позже." : "повторено карточек: \(reviewed). следующий срок Kiosuo посчитает сам.")
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(p.onSurfaceVariant)
                .multilineTextAlignment(.center)
            M3Button("Готово", icon: "checkmark") {
                dismiss()
            }
            Spacer()
        }
    }

    private func answer(known: Bool) {
        guard index < cards.count else { return }
        let card = cards[index]

        if known {
            card.ease = min(3.0, card.ease + 0.1)
            card.intervalDays = max(1, Int(Double(max(1, card.intervalDays)) * card.ease))
            card.dueDate = Calendar.current.date(byAdding: .day, value: card.intervalDays, to: .now) ?? .now
        } else {
            card.ease = max(1.3, card.ease - 0.2)
            card.intervalDays = 0
            card.dueDate = Date().addingTimeInterval(600)
        }
        card.reviews += 1
        try? context.save()

        Haptics.impact(known ? .light : .medium)
        reviewed += 1

        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            flipped = false
            if index + 1 < cards.count {
                index += 1
            } else {
                finished = true
            }
        }
    }
}
