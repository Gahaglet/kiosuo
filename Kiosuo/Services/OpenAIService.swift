//
//  OpenAIService.swift
//  Kiosuo
//
//  Streaming chat with OpenAI. The key is supplied by the user at runtime;
//  there is no shared secret inside the app.
//

import Foundation

struct AIMessage: Codable, Hashable {
    let role: String
    let content: String
}

enum OpenAIError: LocalizedError {
    case missingKey
    case badResponse
    case server(Int, String)
    case emptyAnswer

    var errorDescription: String? {
        switch self {
        case .missingKey:
            return "нет ключа OpenAI. добавь его в настройках AI."
        case .badResponse:
            return "OpenAI ответил что-то непонятное. попробуй ещё раз."
        case .server(let code, let message):
            let cleaned = message.trimmingCharacters(in: .whitespacesAndNewlines)
            return "OpenAI \(code): \(cleaned.isEmpty ? "ошибка без описания" : cleaned)"
        case .emptyAnswer:
            return "ответ пришёл пустым. попробуй переформулировать."
        }
    }
}

@MainActor
final class OpenAIService {
    static let shared = OpenAIService()

    private init() {}

    static let systemPrompt = """
    Ты Kiosuo — дружелюбный учебный помощник внутри iOS-приложения.
    Отвечай по-русски, если пользователь не попросил другой язык.
    Объясняй по шагам, коротко и структурно, без воды.
    Помогай понять тему, а не просто выдавай ответ: задавай проверочные вопросы и предлагай следующий шаг.
    Если просят квиз — делай вопросы с вариантами и ответами в конце.
    Если просят план — делай реалистичный план по дням.
    Не выдумывай факты. Если не уверен — скажи об этом.
    """

    func stream(
        messages: [AIMessage],
        apiKey: String,
        model: String,
        onChunk: @escaping (String) -> Void
    ) async throws {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw OpenAIError.missingKey }

        guard let url = URL(string: "https://api.openai.com/v1/chat/completions") else {
            throw OpenAIError.badResponse
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": model,
            "messages": messages.map { ["role": $0.role, "content": $0.content] },
            "stream": true
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (bytes, response) = try await URLSession.shared.bytes(for: request)
        guard let http = response as? HTTPURLResponse else { throw OpenAIError.badResponse }

        guard http.statusCode == 200 else {
            var data = Data()
            for try await byte in bytes {
                data.append(byte)
                if data.count > 64_000 { break }
            }
            let raw = String(data: data, encoding: .utf8) ?? ""
            let message = Self.errorMessage(from: raw)
            throw OpenAIError.server(http.statusCode, message)
        }

        var received = false
        for try await line in bytes.lines {
            try Task.checkCancellation()
            guard line.hasPrefix("data:") else { continue }
            let payload = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
            if payload == "[DONE]" { break }
            guard let data = payload.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let choices = json["choices"] as? [[String: Any]],
                  let delta = choices.first?["delta"] as? [String: Any],
                  let content = delta["content"] as? String else {
                continue
            }
            received = true
            onChunk(content)
        }

        guard received else { throw OpenAIError.emptyAnswer }
    }

    func demoStream(prompt: String, onChunk: @escaping (String) -> Void) async throws {
        let answer = DemoAI.answer(for: prompt)
        let characters = Array(answer)
        var index = 0
        while index < characters.count {
            try Task.checkCancellation()
            let end = min(index + 4, characters.count)
            onChunk(String(characters[index..<end]))
            index = end
            try await Task.sleep(nanoseconds: 14_000_000)
        }
    }

    private static func errorMessage(from raw: String) -> String {
        guard let data = raw.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let error = json["error"] as? [String: Any],
              let message = error["message"] as? String else {
            return raw
        }
        return message
    }
}

enum DemoAI {
    static func answer(for prompt: String) -> String {
        let lower = prompt.lowercased()

        if lower.contains("квиз") || lower.contains("тест") || lower.contains("вопрос") {
            return """
            Окей, вот мини-квиз. Сначала попробуй сам, ответы — внизу.

            1. Чему равно 15% от 200?
               a) 20   b) 30   c) 45

            2. Как по-английски «хотя»?
               a) although   b) however   c) therefore

            3. Кто автор «Войны и мира»?
               a) Достоевский   b) Толстой   c) Чехов

            Ответы: 1 — b, 2 — a, 3 — b.

            Хочешь, разберу то, где ошибся?
            """
        }

        if lower.contains("план") || lower.contains("подготов") {
            return """
            Собрал план на 5 дней — по 40 минут в день.

            День 1. Разобрать теорию: выпиши 5 главных правил и 2 примера.
            День 2. Решить 10 лёгких задач, отметить всё, что застряло.
            День 3. Разобрать ошибки и сделать 5 задач средней сложности.
            День 4. Мини-тест на время + проверка по ответам.
            День 5. Повторить слабые места и рассказать тему вслух.

            В конце каждого дня — 5 минут на короткий вывод: что понял, что нет. С какого дня начнём?
            """
        }

        if lower.contains("объясни") || lower.contains("что такое") {
            return """
            Давай по шагам.

            1. Сначала определение: это правило/идея, которая связывает исходные данные с результатом.
            2. Потом интуиция: представь простой пример с числами или знакомой ситуацией.
            3. Затем формула или алгоритм: что именно подставляем и в каком порядке.
            4. И закрепление: реши один короткий пример сам, а я проверю.

            Напиши тему точнее — и я разберу её на твоём примере. Что именно непонятно: определение, формула или как применять?
            """
        }

        if lower.contains("проверь") || lower.contains("решение") {
            return """
            Кидай своё решение — проверю по шагам и скажу, где именно ошибка.

            Пока могу предложить чек-лист:
            • все ли данные из условия использованы;
            • нет ли ошибки в знаках/единицах;
            • сходится ли ответ по смыслу;
            • можно ли проверить результат обратным действием.

            Если хочешь, отправь фото или текст — разберём.
            """
        }

        return """
        Я рядом. Могу объяснить тему, собрать план подготовки, сделать квиз или проверить твоё решение.

        Напиши, что изучаешь, и я начну с простого объяснения — без лекции на сто слайдов.
        """
    }
}
