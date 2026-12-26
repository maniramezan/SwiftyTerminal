/// The text of a line being typed, edited at its end.
struct LineBuffer {
    enum Outcome: Equatable {
        case editing
        case submitted
        case endOfInput
    }

    private(set) var text = ""

    mutating func handle(_ key: Key) -> Outcome {
        switch key {
        case .enter:
            return .submitted
        case .endOfInput:
            return text.isEmpty ? .endOfInput : .editing
        case .character(let character):
            text.append(character)
        case .tab:
            text.append("\t")
        case .backspace:
            if !text.isEmpty { text.removeLast() }
        case .deleteWordBackward:
            deleteTrailing { !$0.isLetter && !$0.isNumber }
            deleteTrailing { $0.isLetter || $0.isNumber }
        case .killLine:
            text = ""
        case .killWord:
            deleteTrailing { $0.isWhitespace }
            deleteTrailing { !$0.isWhitespace }
        default:
            break
        }
        return .editing
    }

    private mutating func deleteTrailing(while matches: (Character) -> Bool) {
        while let last = text.last, matches(last) {
            text.removeLast()
        }
    }

    /// What to write to turn the echoed `prompt` + `old` into `prompt` + `new`.
    static func redraw(prompt: String, from old: String, to new: String, columns: Int) -> String {
        if new.hasPrefix(old) {
            return String(new.dropFirst(old.count))
        }
        let width = TextMetrics.displayWidth(prompt + old)
        let rows = max(0, width - 1) / max(1, columns)
        let up = rows > 0 ? "\u{1B}[\(rows)A" : ""
        return "\r\(up)\u{1B}[J\(prompt)\(new)"
    }
}
