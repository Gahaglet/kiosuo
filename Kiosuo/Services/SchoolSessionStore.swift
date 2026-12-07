//
//  SchoolSessionStore.swift
//  Kiosuo
//
//  Keeps the pwa.kiasuo.ru session alive while Kiosuo is open.
//  Tokens are captured from the embedded web login and stored in Keychain.
//  Every 60 seconds the app makes an authenticated GET /diary/me request,
//  which acts as a lightweight presence ping. iOS does not allow reliable
//  one-minute networking in the background, so this runs only in foreground.
//

import Foundation
import SwiftUI
import WebKit

@MainActor
final class SchoolSessionStore: ObservableObject {
    enum Status: Equatable {
        case signedOut
        case checking
        case online
        case offline
        case expired
    }

    private enum Keys {
        static let pingEnabled = "kiosuo.schoolPingEnabled"
        static let lastPing = "kiosuo.schoolLastPing"
    }

    private enum Endpoints {
        static let me = URL(string: "https://diaryapi.kiasuo.ru/diary/me")!
        static let refresh = URL(string: "https://diaryapi.kiasuo.ru/diary/refresh")!
    }

    private enum RefreshOutcome {
        case success
        case rejected
        case failed
    }

    // MARK: - Published state

    @Published private(set) var status: Status
    @Published private(set) var lastPing: Date?
    @Published private(set) var lastError: String?
    @Published private(set) var profileName = ""
    @Published private(set) var profileSchool = ""
    @Published private(set) var hasSession: Bool
    @Published private(set) var isPinging = false
    @Published private(set) var loginSignal = 0

    @Published var isPingEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isPingEnabled, forKey: Keys.pingEnabled)
            if isPingEnabled {
                if isActive && hasSession {
                    startHeartbeat(force: true)
                }
            } else {
                stopHeartbeat()
            }
        }
    }

    // MARK: - Private state

    private(set) var accessToken: String?
    private(set) var refreshToken: String?

    private let session: URLSession
    private var heartbeatTask: Task<Void, Never>?
    private var heartbeatID = UUID()
    private var isActive = false

    init(session: URLSession = .shared) {
        self.session = session

        let access = KeychainStore.read(account: KeychainStore.schoolAccessAccount)
        let refresh = KeychainStore.read(account: KeychainStore.schoolRefreshAccount)
        accessToken = access
        refreshToken = refresh

        let signedIn = !(access ?? "").isEmpty
        hasSession = signedIn
        status = signedIn ? .offline : .signedOut
        lastPing = UserDefaults.standard.object(forKey: Keys.lastPing) as? Date
        isPingEnabled = UserDefaults.standard.object(forKey: Keys.pingEnabled) as? Bool ?? true
    }

    // MARK: - Lifecycle

    func handleScenePhase(_ phase: ScenePhase) {
        switch phase {
        case .active:
            isActive = true
            if hasSession && isPingEnabled {
                startHeartbeat(force: true)
            }
        case .inactive, .background:
            isActive = false
            stopHeartbeat()
        @unknown default:
            break
        }
    }

    private func startHeartbeat(force: Bool = false) {
        if force {
            stopHeartbeat()
        }
        guard heartbeatTask == nil, hasSession, isPingEnabled else { return }

        let id = UUID()
        heartbeatID = id
        heartbeatTask = Task { [weak self] in
            guard let self else { return }

            while !Task.isCancelled {
                await self.ping(allowRefresh: true)
                if Task.isCancelled { break }
                guard self.hasSession, self.isPingEnabled, self.isActive else { break }
                try? await Task.sleep(nanoseconds: 60_000_000_000)
            }

            if self.heartbeatID == id {
                self.heartbeatTask = nil
            }
        }
    }

    private func stopHeartbeat() {
        heartbeatID = UUID()
        heartbeatTask?.cancel()
        heartbeatTask = nil
    }

    // MARK: - Ping

    func pingNow() {
        guard hasSession else { return }
        Task { await ping(allowRefresh: true) }
    }

    private func ping(allowRefresh: Bool) async {
        guard let token = accessToken, !token.isEmpty else {
            hasSession = false
            status = .signedOut
            return
        }

        isPinging = true
        defer { isPinging = false }
        if status != .online {
            status = .checking
        }

        do {
            var request = URLRequest(url: Endpoints.me)
            request.httpMethod = "GET"
            request.timeoutInterval = 20
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Accept")

            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw URLError(.badServerResponse)
            }

            switch http.statusCode {
            case 200..<300:
                applyProfile(from: data)
                markOnline()
            case 401, 403:
                if allowRefresh {
                    switch await refresh() {
                    case .success:
                        await ping(allowRefresh: false)
                    case .rejected:
                        expire()
                    case .failed:
                        lastError = "нет связи с дневником"
                        status = .offline
                    }
                } else {
                    expire()
                }
            case 500..<600:
                lastError = "дневник временно недоступен"
                status = .offline
            default:
                lastError = "неожиданный ответ \(http.statusCode)"
                status = .offline
            }
        } catch {
            if Task.isCancelled || (error as? URLError)?.code == .cancelled {
                return
            }
            lastError = friendly(error)
            status = .offline
        }
    }

    private func markOnline() {
        let now = Date()
        lastPing = now
        UserDefaults.standard.set(now, forKey: Keys.lastPing)
        lastError = nil
        status = .online
    }

    private func refresh() async -> RefreshOutcome {
        guard let token = refreshToken, !token.isEmpty else { return .rejected }

        do {
            var request = URLRequest(url: Endpoints.refresh)
            request.httpMethod = "POST"
            request.timeoutInterval = 20
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.httpBody = try JSONSerialization.data(withJSONObject: ["refresh-token": token])

            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { return .failed }

            if [400, 401, 403, 422].contains(http.statusCode) {
                return .rejected
            }
            guard (200..<300).contains(http.statusCode) else { return .failed }
            guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return .failed
            }

            let access = (object["accessToken"] ?? object["access_token"] ?? object["token"]) as? String
            let refresh = (object["refreshToken"] ?? object["refresh_token"]) as? String
            guard let access, !access.isEmpty else { return .failed }

            accessToken = access
            KeychainStore.save(access, account: KeychainStore.schoolAccessAccount)
            if let refresh, !refresh.isEmpty {
                self.refreshToken = refresh
                KeychainStore.save(refresh, account: KeychainStore.schoolRefreshAccount)
            }
            return .success
        } catch {
            return .failed
        }
    }

    private func expire() {
        stopHeartbeat()
        accessToken = nil
        refreshToken = nil
        KeychainStore.delete(account: KeychainStore.schoolAccessAccount)
        KeychainStore.delete(account: KeychainStore.schoolRefreshAccount)
        hasSession = false
        status = .expired
        lastError = "сессия истекла — войди заново"
        isPinging = false
    }

    // MARK: - Session capture

    func capture(accessToken: String?, refreshToken: String?, fromStorage: Bool = false) {
        guard let access = accessToken?.trimmingCharacters(in: .whitespacesAndNewlines),
              !access.isEmpty else { return }

        // localStorage only holds the access token. Once a refresh token is
        // known, the callback response is the better source of truth.
        if fromStorage && self.refreshToken != nil {
            return
        }

        let refresh = refreshToken?.trimmingCharacters(in: .whitespacesAndNewlines)
        let tokenChanged = access != self.accessToken
        let refreshChanged = (refresh?.isEmpty == false) && refresh != self.refreshToken
        guard tokenChanged || refreshChanged else { return }

        self.accessToken = access
        KeychainStore.save(access, account: KeychainStore.schoolAccessAccount)

        if let refresh, !refresh.isEmpty {
            self.refreshToken = refresh
            KeychainStore.save(refresh, account: KeychainStore.schoolRefreshAccount)
        }

        hasSession = true
        status = .checking
        lastError = nil
        loginSignal += 1
        Haptics.success()

        if isActive && isPingEnabled {
            startHeartbeat(force: true)
        }
    }

    func signOut() {
        stopHeartbeat()
        accessToken = nil
        refreshToken = nil
        KeychainStore.delete(account: KeychainStore.schoolAccessAccount)
        KeychainStore.delete(account: KeychainStore.schoolRefreshAccount)
        UserDefaults.standard.removeObject(forKey: Keys.lastPing)

        hasSession = false
        status = .signedOut
        lastPing = nil
        lastError = nil
        profileName = ""
        profileSchool = ""
        isPinging = false

        clearWebData()
    }

    func clearWebData() {
        WKWebsiteDataStore.default().removeData(
            ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
            modifiedSince: .distantPast
        ) {}
        HTTPCookieStorage.shared.removeCookies(since: .distantPast)
        URLCache.shared.removeAllCachedResponses()
    }

    // MARK: - Profile parsing

    private func applyProfile(from data: Data) {
        guard let root = try? JSONSerialization.jsonObject(with: data) else { return }

        var dictionaries: [[String: Any]] = []
        func collect(_ value: Any, depth: Int) {
            guard depth < 5 else { return }
            if let dict = value as? [String: Any] {
                dictionaries.append(dict)
                for key in ["user", "data", "profile", "student", "account", "result", "me", "school", "organization"] {
                    if let nested = dict[key] {
                        collect(nested, depth: depth + 1)
                    }
                }
            } else if let array = value as? [Any] {
                for item in array {
                    collect(item, depth: depth + 1)
                }
            }
        }
        collect(root, depth: 0)

        func string(in dict: [String: Any], keys: [String]) -> String? {
            for key in keys {
                if let value = dict[key] as? String {
                    let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmed.isEmpty { return trimmed }
                }
            }
            return nil
        }

        let personKeys = ["firstName", "first_name", "lastName", "last_name", "fullName", "full_name", "displayName", "display_name"]
        var userDict = dictionaries.first { string(in: $0, keys: personKeys) != nil }
        if userDict == nil {
            userDict = dictionaries.first { dict in
                string(in: dict, keys: ["name"]) != nil
                    && string(in: dict, keys: ["schoolName", "school_name", "organizationName", "organization_name"]) == nil
                    && dict["students"] == nil
                    && dict["teachers"] == nil
            }
        }
        if let userDict {
            let first = string(in: userDict, keys: ["firstName", "first_name", "name"])
            let last = string(in: userDict, keys: ["lastName", "last_name", "surname", "familyName"])
            let full = string(in: userDict, keys: ["fullName", "full_name", "displayName", "display_name"])

            if let full {
                profileName = full
            } else if let first, let last, first != last {
                profileName = "\(first) \(last)"
            } else if let first {
                profileName = first
            }
        }

        let schoolKeys = ["schoolName", "school_name", "organizationName", "organization_name", "shortName", "short_name"]
        let schoolDict = dictionaries.first { string(in: $0, keys: schoolKeys) != nil }
        if let schoolDict {
            profileSchool = string(in: schoolDict, keys: schoolKeys) ?? profileSchool
        }
    }

    // MARK: - Helpers

    private func friendly(_ error: Error) -> String {
        guard let urlError = error as? URLError else {
            return "не удалось связаться с дневником"
        }
        switch urlError.code {
        case .notConnectedToInternet, .networkConnectionLost:
            return "нет интернета"
        case .timedOut:
            return "дневник не ответил вовремя"
        default:
            return "не удалось связаться с дневником"
        }
    }
}
