import Foundation

/// Turns selected or copied text into a word to add.
public enum TextCleaner {
    /// Trims whitespace and punctuation at the edges; returns nil for empty or overly long text.
    public static func clean(_ raw: String) -> String? {
        let trimSet = CharacterSet.whitespacesAndNewlines
            .union(.punctuationCharacters)
            .union(.symbols)
            .subtracting(CharacterSet(charactersIn: "'-"))
        let collapsed = raw.components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
            .trimmingCharacters(in: trimSet)
        guard !collapsed.isEmpty, collapsed.count <= 80 else { return nil }
        return collapsed
    }

    /// Whether the text looks like a word or a short phrase in any language (for clipboard prefill).
    public static func looksLikeWord(_ raw: String) -> String? {
        guard let s = clean(raw), s.count <= 40, s.split(separator: " ").count <= 4 else { return nil }
        return s.unicodeScalars.contains(where: CharacterSet.letters.contains) ? s : nil
    }
}
