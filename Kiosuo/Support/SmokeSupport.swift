//
//  SmokeSupport.swift
//  Kiosuo
//
//  Debug-only launch flags used by the CI screenshot workflow.
//  They never compile into Release builds.
//

import Foundation
import SwiftData

#if DEBUG
enum SmokeSupport {
    private static let arguments = ProcessInfo.processInfo.arguments

    static var isEnabled: Bool {
        arguments.contains("-kiosuoSmoke")
    }

    static var requestedTab: AppTab? {
        guard let index = arguments.firstIndex(of: "-kiosuoTab"),
              arguments.indices.contains(index + 1) else { return nil }
        return AppTab(rawValue: arguments[index + 1])
    }

    static var wantsPlainStyle: Bool {
        arguments.contains("-kiosuoPlain")
    }

    static var wantsDarkAppearance: Bool {
        arguments.contains("-kiosuoDark")
    }

    static var wantsOnboarding: Bool {
        arguments.contains("-kiosuoOnboarding")
    }

    static var onboardingStep: Int? {
        guard let index = arguments.firstIndex(of: "-kiosuoOnboardingStep"),
              arguments.indices.contains(index + 1) else { return nil }
        return Int(arguments[index + 1])
    }

    static var wantsSchoolSheet: Bool {
        arguments.contains("-kiosuoSchoolSheet")
    }

    static func prepare(_ context: ModelContext) {
        guard isEnabled else { return }

        if !wantsOnboarding {
            UserDefaults.standard.set(true, forKey: "kiosuo.hasOnboarded")
        }
        let nameKey = "kiosuo.userName"
        if (UserDefaults.standard.string(forKey: nameKey) ?? "").isEmpty {
            UserDefaults.standard.set("друг", forKey: nameKey)
        }
        SampleData.seedIfNeeded(context)
    }
}
#endif
