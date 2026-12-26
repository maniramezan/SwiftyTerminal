import Testing

@testable import SwiftyTerminal

@Suite struct LineBufferTests {
    private func typed(_ text: String, then keys: [Key]) -> String {
        var line = LineBuffer()
        for character in text {
            _ = line.handle(.character(character))
        }
        for key in keys {
            _ = line.handle(key)
        }
        return line.text
    }

    @Test(arguments: [
        ("com.example.app", "com.example."),
        ("com.example.", "com."),
        ("one two  ", "one "),
        ("word", ""),
        ("", ""),
    ])
    func altBackspaceDeletesTheLastWord(input: String, expected: String) {
        #expect(typed(input, then: [.deleteWordBackward]) == expected)
    }

    @Test func controlKeysDeleteByCharacterWhitespaceWordAndLine() {
        #expect(typed("ab", then: [.backspace]) == "a")
        #expect(typed("a com.example.app ", then: [.killWord]) == "a ")
        #expect(typed("a b", then: [.killLine]) == "")
        #expect(typed("a", then: [.tab, .left, .escape]) == "a\t")
    }

    @Test func enterSubmitsAndEndOfInputOnlyEndsAnEmptyLine() {
        var line = LineBuffer()
        #expect(line.handle(.endOfInput) == .endOfInput)
        _ = line.handle(.character("a"))
        #expect(line.handle(.endOfInput) == .editing)
        #expect(line.handle(.enter) == .submitted)
    }

    @Test func altBackspaceAndControlBytesDecode() {
        #expect(Key(bytes: [0x1B, 0x7F]) == .deleteWordBackward)
        #expect(Key(bytes: [0x1B, 0x08]) == .deleteWordBackward)
        #expect(Key(bytes: [0x17]) == .killWord)
        #expect(Key(bytes: [0x15]) == .killLine)
    }

    @Test func redrawAppendsOrRepaintsFromThePromptRow() {
        #expect(LineBuffer.redraw(prompt: "> ", from: "a", to: "ab", columns: 80) == "b")
        #expect(LineBuffer.redraw(prompt: "> ", from: "ab", to: "a", columns: 80) == "\r\u{1B}[J> a")
        #expect(
            LineBuffer.redraw(prompt: "> ", from: "abcdefghij", to: "", columns: 5) == "\r\u{1B}[2A\u{1B}[J> "
        )
    }
}
