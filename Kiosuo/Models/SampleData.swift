//
//  SampleData.swift
//  Kiosuo
//
//  First-launch content so the app never opens on a cold, empty dashboard.
//

import Foundation
import SwiftData

enum SampleData {
    static func seedIfNeeded(_ context: ModelContext) {
        let descriptor = FetchDescriptor<Subject>()
        let count = (try? context.fetchCount(descriptor)) ?? 0
        guard count == 0 else { return }
        seed(context)
    }

    static func seed(_ context: ModelContext) {
        let math = Subject(name: "Математика", colorHex: "#FF6FB5", icon: "function")
        let russian = Subject(name: "Русский", colorHex: "#B388FF", icon: "text.book.closed")
        let english = Subject(name: "Английский", colorHex: "#7FB8FF", icon: "globe")
        let history = Subject(name: "История", colorHex: "#FFB38A", icon: "building.columns")
        let physics = Subject(name: "Физика", colorHex: "#64F0C8", icon: "atom")
        let cs = Subject(name: "Информатика", colorHex: "#FFD86B", icon: "chevron.left.forwardslash.chevron.right")
        let subjects = [math, russian, english, history, physics, cs]
        subjects.forEach { context.insert($0) }

        let calendar = Calendar.current
        let today = Date()

        func daysAgo(_ days: Int) -> Date {
            calendar.date(byAdding: .day, value: -days, to: today) ?? today
        }

        let gradePlan: [(Subject, [Int])] = [
            (math, [5, 4, 5, 4]),
            (russian, [4, 5, 4]),
            (english, [5, 5, 4]),
            (history, [4, 4, 3]),
            (physics, [4, 5, 4, 5]),
            (cs, [5, 5, 5])
        ]

        for (subject, values) in gradePlan {
            for (index, value) in values.enumerated() {
                let grade = Grade(
                    subjectID: subject.id,
                    value: value,
                    weight: index == 0 ? 2 : 1,
                    date: daysAgo(values.count - index + 1),
                    note: index == 0 ? "контрольная" : ""
                )
                context.insert(grade)
            }
        }

        let tasks: [StudyTask] = [
            StudyTask(
                title: "Домашка по математике",
                details: "№ 421–428, повторить теорему Виета",
                dueDate: today,
                priority: 2,
                subjectID: math.id
            ),
            StudyTask(
                title: "Эссе по английскому",
                details: "200 слов про любимое место",
                dueDate: calendar.date(byAdding: .day, value: 1, to: today) ?? today,
                priority: 1,
                subjectID: english.id
            ),
            StudyTask(
                title: "Конспект по истории",
                details: "Реформы Александра II",
                dueDate: calendar.date(byAdding: .day, value: 3, to: today) ?? today,
                priority: 0,
                subjectID: history.id
            ),
            StudyTask(
                title: "Повторить формулы",
                details: "Кинематика, 10 минут",
                dueDate: daysAgo(1),
                isDone: true,
                priority: 1,
                subjectID: physics.id
            )
        ]
        tasks.forEach { context.insert($0) }

        let deck = Deck(name: "Английский: слова")
        context.insert(deck)
        let cards: [(String, String)] = [
            ("improve", "улучшать"),
            ("although", "хотя"),
            ("research", "исследование"),
            ("available", "доступный"),
            ("achieve", "достигать"),
            ("however", "однако")
        ]
        for (front, back) in cards {
            context.insert(Flashcard(deckID: deck.id, front: front, back: back))
        }

        for index in 0..<7 {
            let minutes = [25, 50, 25, 75, 25, 0, 50][index]
            guard minutes > 0 else { continue }
            context.insert(
                StudySession(
                    date: daysAgo(index),
                    minutes: minutes,
                    label: index % 2 == 0 ? "Фокус" : "Домашка"
                )
            )
        }

        try? context.save()
    }

    static func wipe(_ context: ModelContext) {
        try? context.delete(model: Grade.self)
        try? context.delete(model: StudyTask.self)
        try? context.delete(model: Flashcard.self)
        try? context.delete(model: Deck.self)
        try? context.delete(model: ChatMessage.self)
        try? context.delete(model: ChatThread.self)
        try? context.delete(model: StudySession.self)
        try? context.delete(model: Subject.self)
        try? context.save()
    }
}
