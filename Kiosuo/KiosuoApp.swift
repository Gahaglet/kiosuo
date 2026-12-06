//
//  KiosuoApp.swift
//  Kiosuo
//

import SwiftUI
import SwiftData

@main
struct KiosuoApp: App {
    @StateObject private var theme = ThemeManager()
    private let container: ModelContainer

    init() {
        let schema = Schema([
            Subject.self,
            Grade.self,
            StudyTask.self,
            Deck.self,
            Flashcard.self,
            ChatThread.self,
            ChatMessage.self,
            StudySession.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Не удалось открыть локальную базу Kiosuo: \(error)")
        }

        #if DEBUG
        SmokeSupport.prepare(container.mainContext)
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(theme)
                .preferredColorScheme(theme.colorScheme)
        }
        .modelContainer(container)
    }
}
