import Foundation

struct KeyValueBlock {
    var values: [String: String]
    var startLine: Int
    var source: String?

    init(body: String, startLine: Int, source: String?) {
        self.startLine = startLine
        self.source = source
        self.values = body.components(separatedBy: .newlines).reduce(into: [String: String]()) { result, line in
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, !trimmed.hasPrefix("#"), let separator = trimmed.firstIndex(of: ":") else {
                return
            }

            let key = String(trimmed[..<separator]).trimmingCharacters(in: .whitespacesAndNewlines)
            let value = String(trimmed[trimmed.index(after: separator)...]).trimmingCharacters(in: .whitespacesAndNewlines)
            result[key] = value
        }
    }

    func required(_ key: String) throws -> String {
        guard let value = values[key], !value.isEmpty else {
            throw BlockParseError.missingField(key)
        }
        return value
    }

    func optional(_ key: String) -> String? {
        guard let value = values[key], !value.isEmpty else {
            return nil
        }
        return value
    }
}

enum BlockParseError: LocalizedError {
    case missingField(String)
    case invalidField(String, String)

    var errorDescription: String? {
        switch self {
        case .missingField(let key):
            return "Missing required field '\(key)'"
        case .invalidField(let key, let value):
            return "Invalid value for '\(key)': \(value)"
        }
    }
}

