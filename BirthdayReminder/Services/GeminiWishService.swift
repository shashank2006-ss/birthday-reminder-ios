import Foundation
import Security

public enum WishTone: String, CaseIterable, Identifiable {
    case warm
    case funny
    case heartfelt
    case short
    case formal
    case poetic

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .warm: return "🎉 Warm"
        case .funny: return "😂 Funny"
        case .heartfelt: return "💖 Heartfelt"
        case .short: return "✨ Short & Sweet"
        case .formal: return "💼 Formal"
        case .poetic: return "🎭 Poetic"
        }
    }

    public var promptInstruction: String {
        switch self {
        case .warm: return "warm, joyful, and celebratory"
        case .funny: return "witty, lighthearted, and genuinely funny without being mean"
        case .heartfelt: return "deeply touching, sincere, and emotionally meaningful"
        case .short: return "crisp, upbeat, and concise (1-2 short sentences)"
        case .formal: return "polite, respectful, and professional"
        case .poetic: return "lyrical, uplifting, and memorable like a mini poem"
        }
    }
}

public enum GeminiServiceError: LocalizedError {
    case missingApiKey
    case invalidURL
    case apiError(String)
    case invalidResponse

    public var errorDescription: String? {
        switch self {
        case .missingApiKey:
            return "Gemini API key is not configured."
        case .invalidURL:
            return "Invalid Gemini API endpoint URL."
        case .apiError(let message):
            return message
        case .invalidResponse:
            return "Unexpected response from Gemini API."
        }
    }
}

@MainActor
public final class GeminiWishService: ObservableObject {
    public static let shared = GeminiWishService()

    private let keychainService = "com.birthdayreminder.ios.gemini"
    private let keychainAccount = "gemini_api_key"
    private let modelName = "gemini-4-hydrogen"
    private let interactionsEndpoint = "https://generativelanguage.googleapis.com/v1/interactions"

    @Published public private(set) var hasApiKey: Bool = false

    private init() {
        hasApiKey = !getApiKey().isEmpty
    }

    public func getApiKey() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              let data = result as? Data,
              let key = String(data: data, encoding: .utf8) else {
            return ""
        }
        return key.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func saveApiKey(_ key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        clearApiKey()
        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else {
            hasApiKey = false
            return
        }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        SecItemAdd(query as CFDictionary, nil)
        hasApiKey = true
    }

    public func clearApiKey() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
        SecItemDelete(query as CFDictionary)
        hasApiKey = false
    }

    public func generateWishes(
        recipientName: String,
        turningAge: Int?,
        platformName: String,
        tone: WishTone,
        personalNote: String
    ) async throws -> [String] {
        let apiKey = getApiKey()
        guard !apiKey.isEmpty else {
            throw GeminiServiceError.missingApiKey
        }

        let targetName = recipientName.trimmingCharacters(in: .whitespacesAndNewlines)
        let effectiveName = targetName.isEmpty ? "my friend" : targetName
        let ageClause = turningAge.map { "They are turning \($0) years old. " } ?? ""
        let trimmedNote = personalNote.trimmingCharacters(in: .whitespacesAndNewlines)
        let noteClause = trimmedNote.isEmpty ? "" : "Personal details/relationship: \(trimmedNote). "

        let systemInstruction = """
        You craft ready-to-send birthday messages tailored to the recipient and messaging app. \
        Return natural, authentic messages without placeholders like [Name] unless no name was given.
        """

        let prompt = """
        Write 3 distinct birthday wish options for \(effectiveName). \(ageClause)\
        The message will be sent via \(platformName). Tone: \(tone.promptInstruction). \(noteClause)\
        Make each option unique in phrasing and suitable to send directly as-is.
        """

        let schema: [String: Any] = [
            "type": "object",
            "properties": [
                "wishes": [
                    "type": "array",
                    "items": ["type": "string"],
                    "description": "Exactly 3 distinct birthday wish messages."
                ]
            ],
            "required": ["wishes"]
        ]

        let outputText = try await callInteractionsAPI(
            apiKey: apiKey,
            systemInstruction: systemInstruction,
            input: prompt,
            schema: schema
        )

        guard let data = outputText.data(using: .utf8),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawWishes = json["wishes"] as? [String] else {
            throw GeminiServiceError.invalidResponse
        }

        let wishes = rawWishes.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        guard !wishes.isEmpty else {
            throw GeminiServiceError.invalidResponse
        }
        return wishes
    }

    public func rewriteWish(
        currentMessage: String,
        recipientName: String,
        turningAge: Int?,
        platformName: String,
        tone: WishTone,
        personalNote: String
    ) async throws -> String {
        let apiKey = getApiKey()
        guard !apiKey.isEmpty else {
            throw GeminiServiceError.missingApiKey
        }

        let targetName = recipientName.trimmingCharacters(in: .whitespacesAndNewlines)
        let effectiveName = targetName.isEmpty ? "the recipient" : targetName
        let ageClause = turningAge.map { "Turning age: \($0). " } ?? ""
        let trimmedNote = personalNote.trimmingCharacters(in: .whitespacesAndNewlines)
        let noteClause = trimmedNote.isEmpty ? "" : "Extra context: \(trimmedNote). "

        let systemInstruction = """
        You polish and rewrite birthday messages to match the requested tone while keeping the sender's intent. \
        Return only the rewritten message inside the JSON field.
        """

        let prompt = """
        Rewrite this birthday message for \(effectiveName) (to send via \(platformName)) \
        with a \(tone.promptInstruction) tone. \(ageClause)\(noteClause)

        Draft message:
        "\(currentMessage)"
        """

        let schema: [String: Any] = [
            "type": "object",
            "properties": [
                "rewritten_wish": [
                    "type": "string",
                    "description": "The rewritten birthday message ready to send."
                ]
            ],
            "required": ["rewritten_wish"]
        ]

        let outputText = try await callInteractionsAPI(
            apiKey: apiKey,
            systemInstruction: systemInstruction,
            input: prompt,
            schema: schema
        )

        guard let data = outputText.data(using: .utf8),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rewritten = (json["rewritten_wish"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !rewritten.isEmpty else {
            throw GeminiServiceError.invalidResponse
        }
        return rewritten
    }

    private func callInteractionsAPI(
        apiKey: String,
        systemInstruction: String,
        input: String,
        schema: [String: Any]
    ) async throws -> String {
        guard let url = URL(string: interactionsEndpoint) else {
            throw GeminiServiceError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")

        let payload: [String: Any] = [
            "model": modelName,
            "system_instruction": systemInstruction,
            "input": input,
            "store": false,
            "response_format": [
                "type": "text",
                "mime_type": "application/json",
                "schema": schema
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw GeminiServiceError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            if let errJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errObj = errJson["error"] as? [String: Any],
               let message = errObj["message"] as? String,
               !message.isEmpty {
                throw GeminiServiceError.apiError(message)
            }
            throw GeminiServiceError.apiError("HTTP \(httpResponse.statusCode) from Gemini API")
        }

        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let steps = root["steps"] as? [[String: Any]] else {
            throw GeminiServiceError.invalidResponse
        }

        var combinedText = ""
        for step in steps {
            guard (step["type"] as? String) == "model_output",
                  let contents = step["content"] as? [[String: Any]] else {
                continue
            }
            for part in contents {
                if (part["type"] as? String) == "text", let text = part["text"] as? String {
                    combinedText += text
                }
            }
        }

        let trimmed = combinedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw GeminiServiceError.invalidResponse
        }
        return trimmed
    }
}
