import Foundation

public struct DiaryMessage: Codable, Sendable {
    public let role: String
    public let content: String

    public init(role: String, content: String) {
        self.role = role
        self.content = content
    }
}

public enum FoundryError: Error, CustomStringConvertible {
    case badStatus(Int, String)
    case emptyReply
    case transport(Error)

    public var description: String {
        switch self {
        case .badStatus(let code, let body):
            return "Foundry request failed (HTTP \(code)): \(body)"
        case .emptyReply:
            return "Foundry returned no text content."
        case .transport(let error):
            return "Network error talking to Foundry: \(error.localizedDescription)"
        }
    }
}

/// Minimal client for the Anthropic Messages API as exposed through Azure AI Foundry.
public final class FoundryClient: Sendable {
    private let config: FoundryConfig
    private let session: URLSession

    public init(config: FoundryConfig, session: URLSession = .shared) {
        self.config = config
        self.session = session
    }

    private struct ThinkingConfig: Encodable {
        let type = "disabled"
    }

    private struct RequestBody: Encodable {
        let model: String
        let max_tokens: Int
        let system: String?
        let messages: [DiaryMessage]
        let thinking = ThinkingConfig()
    }

    private struct ResponseBody: Decodable {
        struct ContentBlock: Decodable {
            let type: String
            let text: String?
        }
        let content: [ContentBlock]
    }

    /// Sends the conversation so far and returns the assistant's reply text.
    public func reply(to messages: [DiaryMessage], system: String? = nil, maxTokens: Int = 400) async throws -> String {
        var request = URLRequest(url: config.baseURL.appendingPathComponent("v1/messages"))
        request.httpMethod = "POST"
        request.timeoutInterval = 25
        request.setValue(config.apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue(config.anthropicVersion, forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "content-type")

        let body = RequestBody(model: config.model, max_tokens: maxTokens, system: system, messages: messages)
        request.httpBody = try JSONEncoder().encode(body)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw FoundryError.transport(error)
        }

        guard let http = response as? HTTPURLResponse else {
            throw FoundryError.badStatus(-1, "no HTTP response")
        }
        guard (200..<300).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? "<unreadable body>"
            throw FoundryError.badStatus(http.statusCode, text)
        }

        let decoded = try JSONDecoder().decode(ResponseBody.self, from: data)
        let text = decoded.content.compactMap(\.text).joined()
        guard !text.isEmpty else { throw FoundryError.emptyReply }
        return text
    }
}
