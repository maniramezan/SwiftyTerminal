/// Rows aligned into columns by display width, with a bold header and a rule beneath it.
public struct Table: Sendable, Equatable {
    /// Column titles.
    public var headers: [String]
    /// Cell text per row; short rows are padded with empty cells.
    public var rows: [[String]]

    /// Creates a table.
    ///
    /// - Parameters:
    ///   - headers: Column titles; an empty array omits the header row.
    ///   - rows: Rows of cell text. Missing cells are treated as empty strings.
    public init(headers: [String], rows: [[String]]) {
        self.headers = headers
        self.rows = rows
    }

    /// Aligns columns by display width, sharing available space among wider columns.
    /// When even one cell per column plus separators cannot fit, rows stack vertically.
    ///
    /// - Parameters:
    ///   - styler: The styling policy applied to rendered text.
    ///   - unicode: Whether to use Unicode rules and truncation marks.
    ///   - maximumWidth: The line width in columns, or nil for natural widths. Nonpositive widths hide the table.
    public func render(styler: Styler, unicode: Bool, maximumWidth: Int? = nil) -> [String] {
        let limit = maximumWidth ?? .max
        guard limit > 0 else { return [] }
        var widths = headers.map(TextMetrics.displayWidth)
        for row in rows {
            for (index, cell) in row.enumerated() {
                if index == widths.count { widths.append(0) }
                widths[index] = max(widths[index], TextMetrics.displayWidth(cell))
            }
        }
        guard !widths.isEmpty else { return [] }

        func fit(_ cell: String, width: Int) -> String {
            guard maximumWidth != nil else { return cell }
            let text = cell.utf8.contains(where: { $0 < 32 || $0 == 127 }) ? TextMetrics.sanitized(cell) : cell
            guard TextMetrics.displayWidth(text) > width else { return text }
            let marker = unicode ? "…" : String(repeating: ".", count: min(3, width))
            return TextMetrics.truncate(text, toWidth: width, ellipsis: marker)
        }

        let spacing = "  "
        let available = limit - (widths.count - 1) * spacing.count
        if available < widths.count {
            var lines = [String]()
            if !headers.isEmpty {
                lines += headers.map { styler.bold(fit($0, width: limit)) }
            }
            for row in rows {
                if !lines.isEmpty { lines.append("") }
                lines += row.map { fit($0, width: limit) }
            }
            return lines
        }
        if widths.reduce(0, +) > available {
            var remaining = available
            let order = widths.indices.sorted { widths[$0] < widths[$1] }
            for (offset, column) in order.enumerated() {
                widths[column] = min(widths[column], remaining / (order.count - offset))
                remaining -= widths[column]
            }
        }

        func line(_ row: [String], style: (String) -> String = { $0 }) -> String {
            guard let last = row.lastIndex(where: { !$0.allSatisfy { $0 == " " } }) else { return "" }
            return (0...last).map { column in
                var text = fit(row[column], width: widths[column])
                if column == last {
                    while text.last == " " { text.removeLast() }
                    return style(text)
                }
                return style(TextMetrics.padRight(text, toWidth: widths[column]))
            }.joined(separator: spacing)
        }

        var lines = [String]()
        if !headers.isEmpty {
            lines.append(line(headers, style: styler.bold))
            let rule = unicode ? "─" : "-"
            lines.append(styler.dim(widths.map { String(repeating: rule, count: $0) }.joined(separator: spacing)))
        }
        lines += rows.map { line($0) }
        return lines
    }
}
