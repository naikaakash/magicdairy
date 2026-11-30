import Foundation

/// Connection details for the Azure AI Foundry Anthropic-compatible endpoint.
/// Loaded from environment variables so no secrets ever live in source.
public struct FoundryConfig: Sendable {
    public let baseURL: URL
    public let apiKey: String
    public let model: String
    public let anthropicVersion: String

    public init(baseURL: URL, apiKey: String, model: String, anthropicVersion: String = "2023-06-01") {
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.model = model
        self.anthropicVersion = anthropicVersion
    }

    public enum ConfigError: Error, CustomStringConvertible {
        case missingEnvVar(String)
        case invalidBaseURL(String)

        public var description: String {
            switch self {
            case .missingEnvVar(let name):
                return "Missing environment variable \(name). Source your .env and ~/.zshrc before running (e.g. `set -a; source .env; set +a; source ~/.zshrc`)."
            case .invalidBaseURL(let value):
                return "ANTHROPIC_FOUNDRY_BASE_URL is not a valid URL: \(value)"
            }
        }
    }

    /// Reads ANTHROPIC_FOUNDRY_BASE_URL, ANTHROPIC_FOUNDRY_API_KEY and
    /// ANTHROPIC_DEFAULT_SONNET_MODEL from the process environment.
    public static func fromEnvironment() throws -> FoundryConfig {
        let env = ProcessInfo.processInfo.environment

        guard let baseURLString = env["ANTHROPIC_FOUNDRY_BASE_URL"] else {
            throw ConfigError.missingEnvVar("ANTHROPIC_FOUNDRY_BASE_URL")
        }
        guard let baseURL = URL(string: baseURLString) else {
            throw ConfigError.invalidBaseURL(baseURLString)
        }
        guard let apiKey = env["ANTHROPIC_FOUNDRY_API_KEY"], !apiKey.isEmpty else {
            throw ConfigError.missingEnvVar("ANTHROPIC_FOUNDRY_API_KEY")
        }
        let model = env["ANTHROPIC_DEFAULT_SONNET_MODEL"] ?? "claude-sonnet-5"

        return FoundryConfig(baseURL: baseURL, apiKey: apiKey, model: model)
    }
}
