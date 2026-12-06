//
//  Models.swift
//  Kiosuo
//
//  Local-first SwiftData models. No school diary integration, no network
//  sync: everything here belongs to the person using the app.
//

import Foundation
import SwiftData

@Model
final class Subject {
    @Attribute(.unique) var id: UUID
    var name: String
    var colorHex: String
    var icon: String
    var createdAt: Date

    init(id: UUID = UUID(), name: String, colorHex: String, icon: String, createdAt: Date = .now) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.icon = icon
        self.createdAt = createdAt
    }
}

@Model
final class Grade {
    @Attribute(.unique) var id: UUID
    var subjectID: UUID
    var value: Int
    var weight: Double
    var date: Date
    var note: String

    init(id: UUID = UUID(), subjectID: UUID, value: Int, weight: Double = 1, date: Date = .now, note: String = "") {
        self.id = id
        self.subjectID = subjectID
        self.value = value
        self.weight = weight
        self.date = date
        self.note = note
    }
}

@Model
final class StudyTask {
    @Attribute(.unique) var id: UUID
    var title: String
    var details: String
    var dueDate: Date
    var isDone: Bool
    var priority: Int
    var subjectID: UUID?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        details: String = "",
        dueDate: Date = .now,
        isDone: Bool = false,
        priority: Int = 1,
        subjectID: UUID? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.details = details
        self.dueDate = dueDate
        self.isDone = isDone
        self.priority = priority
        self.subjectID = subjectID
        self.createdAt = createdAt
    }
}

@Model
final class Deck {
    @Attribute(.unique) var id: UUID
    var name: String
    var createdAt: Date

    init(id: UUID = UUID(), name: String, createdAt: Date = .now) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
    }
}

@Model
final class Flashcard {
    @Attribute(.unique) var id: UUID
    var deckID: UUID
    var front: String
    var back: String
    var ease: Double
    var intervalDays: Int
    var dueDate: Date
    var reviews: Int

    init(
        id: UUID = UUID(),
        deckID: UUID,
        front: String,
        back: String,
        ease: Double = 2.3,
        intervalDays: Int = 0,
        dueDate: Date = .now,
        reviews: Int = 0
    ) {
        self.id = id
        self.deckID = deckID
        self.front = front
        self.back = back
        self.ease = ease
        self.intervalDays = intervalDays
        self.dueDate = dueDate
        self.reviews = reviews
    }
}

@Model
final class ChatThread {
    @Attribute(.unique) var id: UUID
    var title: String
    var createdAt: Date
    var updatedAt: Date

    init(id: UUID = UUID(), title: String, createdAt: Date = .now, updatedAt: Date = .now) {
        self.id = id
        self.title = title
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

@Model
final class ChatMessage {
    @Attribute(.unique) var id: UUID
    var threadID: UUID
    var role: String
    var content: String
    var createdAt: Date

    init(id: UUID = UUID(), threadID: UUID, role: String, content: String, createdAt: Date = .now) {
        self.id = id
        self.threadID = threadID
        self.role = role
        self.content = content
        self.createdAt = createdAt
    }
}

@Model
final class StudySession {
    @Attribute(.unique) var id: UUID
    var date: Date
    var minutes: Int
    var label: String

    init(id: UUID = UUID(), date: Date = .now, minutes: Int, label: String = "Фокус") {
        self.id = id
        self.date = date
        self.minutes = minutes
        self.label = label
    }
}

// MARK: - Calculations

extension Array where Element == Grade {
    var weightedAverage: Double? {
        let totalWeight = reduce(0.0) { $0 + Swift.max(0.1, $1.weight) }
        guard totalWeight > 0 else { return nil }
        let sum = reduce(0.0) { $0 + Double($1.value) * Swift.max(0.1, $1.weight) }
        return sum / totalWeight
    }
}

extension Subject {
    func grades(in all: [Grade]) -> [Grade] {
        all.filter { $0.subjectID == id }
    }

    func average(in all: [Grade]) -> Double? {
        grades(in: all).weightedAverage
    }
}

extension Array where Element == StudySession {
    var totalMinutes: Int {
        reduce(0) { $0 + $1.minutes }
    }
}
