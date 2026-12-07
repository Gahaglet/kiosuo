//
//  KiosuoApp.swift
//  Kiosuo
//

import SwiftUI
import SwiftData

@main
struct KiosuoApp: App {
    @StateObject private var theme = ThemeManager()
    @StateObject private var school = SchoolSessionStore()
    @Environment(\.scenePhase) private var scenePhase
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
                .environmentObject(school)
                .preferredColorScheme(theme.colorScheme)
                .onChange(of: scenePhase, initial: true) { _, phase in
                    school.handleScenePhase(phase)
                }
        }
        .modelContainer(container)
    }
}
