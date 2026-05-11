import Foundation

public struct MarkdownBlock: Hashable {
    public var language: String
    public var body: String
    public var startLine: Int

    public init(language: String, body: String, startLine: Int) {
        self.language = language
        self.body = body
        self.startLine = startLine
    }
}

public struct ParseIssue: Identifiable, Hashable {
    public var id = UUID()
    public var source: String?
    public var line: Int?
    public var message: String

    public init(source: String? = nil, line: Int? = nil, message: String) {
        self.source = source
        self.line = line
        self.message = message
    }

    public var readableMessage: String {
        let location = [source, line.map { "line \($0)" }].compactMap { $0 }.joined(separator: ":")
        return location.isEmpty ? message : "\(location): \(message)"
    }
}

public struct ParseResult<Value> {
    public var values: [Value]
    public var issues: [ParseIssue]

    public init(values: [Value] = [], issues: [ParseIssue] = []) {
        self.values = values
        self.issues = issues
    }
}

enum MarkdownBlockExtractor {
    static func blocks(in markdown: String) -> [MarkdownBlock] {
        let lines = markdown.components(separatedBy: .newlines)
        var blocks: [MarkdownBlock] = []
        var currentLanguage: String?
        var currentLines: [String] = []
        var startLine = 0

        for (index, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if let language = currentLanguage {
                if trimmed == "```" {
                    blocks.append(MarkdownBlock(language: language, body: currentLines.joined(separator: "\n"), startLine: startLine))
                    currentLanguage = nil
                    currentLines = []
                    startLine = 0
                } else {
                    currentLines.append(line)
                }
            } else if trimmed.hasPrefix("```") {
                let language = String(trimmed.dropFirst(3)).trimmingCharacters(in: .whitespacesAndNewlines)
                if !language.isEmpty {
                    currentLanguage = language
                    currentLines = []
                    startLine = index + 1
                }
            }
        }

        return blocks
    }
}

enum FrontMatter {
    static func value(_ key: String, in markdown: String) -> String? {
        let lines = markdown.components(separatedBy: .newlines)
        guard lines.first?.trimmingCharacters(in: .whitespacesAndNewlines) == "---" else {
            return nil
        }

        for line in lines.dropFirst() {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed == "---" { return nil }
            guard let separator = trimmed.firstIndex(of: ":") else { continue }
            let parsedKey = String(trimmed[..<separator]).trimmingCharacters(in: .whitespacesAndNewlines)
            if parsedKey == key {
                return String(trimmed[trimmed.index(after: separator)...]).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        return nil
    }
}

