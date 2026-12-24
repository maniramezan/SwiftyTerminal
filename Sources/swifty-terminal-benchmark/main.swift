import Foundation
import SwiftyTerminal

struct Measurement: Codable {
    let milliseconds: Double
    let checksum: Int
}

func measure(_ operation: () -> Int) -> Measurement {
    let expected = operation()
    let samples = (0..<5).map { _ in
        let duration = ContinuousClock().measure {
            precondition(operation() == expected)
        }
        let parts = duration.components
        return Double(parts.seconds) * 1000 + Double(parts.attoseconds) / 1e15
    }
    return Measurement(milliseconds: samples.sorted()[2], checksum: expected)
}

let options = (0..<10_000).map { "Item \($0)" }
let table = Table(headers: ["Name", "Group", "Count"], rows: options.map { [$0, "Example", "123"] })
let menu = SelectionMenu(title: "Choose", options: options, allowsMultiple: true)
var filtered = menu
_ = filtered.handle(.character("/"))
_ = filtered.handle(.character("1"))

func navigation(_ initial: SelectionMenu) -> Int {
    var menu = initial
    var bytes = 0
    for _ in 0..<100 {
        _ = menu.handle(.down)
        bytes += menu.render(styler: .plain).reduce(0) { $0 + $1.utf8.count }
    }
    return bytes
}

let results = [
    "ASCII table": measure {
        table.render(styler: .plain, unicode: true).reduce(0) { $0 + $1.utf8.count }
    },
    "Filter edit": measure {
        var editing = menu
        _ = editing.handle(.character("/"))
        _ = editing.handle(.character("1"))
        return editing.visibleIndexes.count
    },
    "Menu navigation": measure { navigation(menu) },
    "Filtered navigation": measure { navigation(filtered) },
]
let encoder = JSONEncoder()
encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
print(String(decoding: try encoder.encode(results), as: UTF8.self))

if let path = CommandLine.arguments.dropFirst().first {
    let data = try Data(contentsOf: URL(fileURLWithPath: path))
    let baseline = try JSONDecoder().decode([String: Measurement].self, from: data)
    var failed = false
    for (name, result) in results {
        guard let previous = baseline[name], previous.checksum == result.checksum else {
            print("Incompatible baseline for \(name)")
            failed = true
            continue
        }
        if result.milliseconds > previous.milliseconds * 1.5 {
            print("Regression in \(name) from \(previous.milliseconds) ms to \(result.milliseconds) ms")
            failed = true
        }
    }
    if failed { exit(1) }
}
