# SwiftyTerminal

[![CI](https://github.com/maniramezan/SwiftyTerminal/actions/workflows/ci.yml/badge.svg)](https://github.com/maniramezan/SwiftyTerminal/actions/workflows/ci.yml)

Rich terminal UX for Swift command-line tools: colors, prompts, spinners, progress, step lists,
live command output, tables and alert boxes, with plain-text fallbacks for CI and redirected I/O.
Shared by amoo and ShipIt.

```swift
.package(url: "https://github.com/maniramezan/SwiftyTerminal.git", .upToNextMinor(from: "0.2.0"))
```

| Product | Contents |
| --- | --- |
| `SwiftyTerminal` | Everything below. No system-library dependencies. |
| `SwiftyTerminalLineEditor` | REPL input with libedit history and tab completion on macOS, plain line input on Linux. |
| `SwiftyTerminalTesting` | `ScriptedTerminal`, a fake terminal for testing prompts and progress. |

Requires Swift 6.2 and macOS 15 or Linux.

On Linux, the line editor uses plain input by default. For interactive history and tab completion,
install `libedit-dev` on Ubuntu and add `traits: ["LinuxLibedit"]` to the package dependency.
To try it from a checkout, run `swift run --traits LinuxLibedit swifty-terminal-demo line-editor`.
Redirected streams and `TERM=dumb` use plain input.

## Try the demo

Run the demo from a checkout with Swift 6.2 or later:

```bash
swift run swifty-terminal-demo
```

Choose a component from the menu to try it, then return to the menu to explore another.
Each prompt and progress component has its own entry. Select Exit or cancel the menu to quit.
Choose Color theme to change the accent for the rest of the demo, using a named color or custom RGB values.
Redirected input and `TERM=dumb` use a numbered menu.

You can also run a section directly:

```bash
swift run swifty-terminal-demo output
swift run swifty-terminal-demo progress
swift run swifty-terminal-demo prompts
swift run swifty-terminal-demo line-editor
```

Use `swift run swifty-terminal-demo all` for the sequential tour.

## Prompts

```swift
let prompter = Prompter()
let scheme = prompter.ask("Xcode scheme", default: "MyApp")
let password = prompter.askSecret("Keystore password")
let upload = prompter.confirm("Upload to TestFlight?", default: false)
let action = prompter.askKey("Tests failed", keys: ["r", "s", "a"], default: "r")
let track = prompter.choose("Play track", options: ["internal", "beta", "production"], default: 0)
let devices = prompter.chooseMany("Devices", options: deviceNames, defaults: [0])
```

`ask` reads free text, `askSecret` hides input, and `confirm` accepts a single `y` or `n` key.

On a terminal, `choose` and `chooseMany` are arrow-key menus (radio buttons and checkboxes) with
Up/Down to move, Left/Right (or PageUp/PageDown) to jump a page, and `/` to filter long lists.
In multi-select menus, Space toggles the focused option. Outside filter mode, `a` toggles all options.
While filtering, letters extend the query and Esc clears it. Tab toggles all matching
options across pages. Forward Delete clears matching selections. Both leave hidden selections
alone. Clear the filter first to apply either shortcut to the entire list.
Menus collapse to a one-line answer when done. When input is redirected
or `TERM=dumb`, they fall back to numbered lists (`1,3`, `2-4`, `all`), so `printf '2\ny\n' | tool`
works. Every question returns `nil` when the user cancels (Esc, Ctrl-C in a menu, Ctrl-D).

Depend on the `Prompting` protocol in command logic and pass a fake in tests, or test the prompts
themselves with `ScriptedTerminal`:

```swift
let terminal = ScriptedTerminal(.key(.down), .key(.enter))
#expect(Prompter(terminal: terminal).choose("Platform", options: ["iOS", "Android"], default: 0) == 1)
```

## Progress

All progress output goes to stderr, so `--json` stdout stays clean, and it only animates when stderr
is a terminal.

```swift
let inspection = try await withSpinner("Inspecting project") { try await inspector.inspect() }

let bar = ProgressBar("Uploading")
await bar.update(completed: sent, total: size)
await bar.succeed("Uploaded build 42")

let steps = StepList(["Build", "Test", "Upload"])
await steps.start("Build"); await steps.succeed("Build")
await steps.finish()

let tail = LiveTail("xcodebuild", visibleLineCount: 5)
await tail.start()
for try await line in output { await tail.append(line + "\n") }
await tail.succeed()
```

The live tail displays the last five lines and replays retained output on failure.
Live tails bound retained output by line and byte count and coalesce redraws. Secret prompts preserve
leading and trailing spaces in passwords.

Spinners wait 150 ms before drawing, so fast operations never flicker. Without a terminal, step lists
and live tails write plain lines that read well in CI logs.

## Output

Console tables fit the selected terminal stream. Short columns keep their natural widths and
long cells truncate to share the remaining space. Very narrow terminals stack each row vertically
with blank lines between rows. Redirected output preserves full values. For explicit sizing, use
`Table.render(styler:unicode:maximumWidth:)` and pass a column count or `nil` for natural widths.

```swift
let console = Console(colorMode: options.color)
console.header("Doctor")
console.check("Xcode 26.1", passed: true)
console.keyValue("Shipfile", path)
console.warning("Signing identity expires in 9 days")
console.table(headers: ["Device", "State"], rows: rows)
console.alert(.error, title: "Upload failed", lines: [reason], nextSteps: ["Run shipit doctor"])
```

`Console` accepts `.auto`, `.always`, or `.never` for its color mode.
Color follows `NO_COLOR`, `FORCE_COLOR`, `TERM=dumb` and whether the stream is a terminal, decided per
stream. Glyphs and box drawing fall back to ASCII when the effective locale is not UTF-8
(`LC_ALL`, then `LC_CTYPE`, then `LANG`). `TextMetrics` measures
and truncates by display width, so CJK text and emoji line up.

## Color themes

Pass one `TerminalTheme` to prompts, output and progress components:

```swift
let theme = TerminalTheme(accent: .rgb(120, 80, 255))
let console = Console(theme: theme)
let prompter = Prompter(theme: theme)
let bar = ProgressBar("Uploading", theme: theme)
```

Themes accept `TerminalColor` values: named colors such as `.magenta` and `.brightCyan`, or
`.rgb(red, green, blue)` with `UInt8` channels from 0 to 255. Customize `success`,
`error`, `warning` and `info` independently; omitted roles keep their defaults. `Spinner`,
`withSpinner`, `StepList`, `LiveTail` and `Styler` also accept `theme:`. Use `Styler.accent`,
`success`, `error`, `warning` and `info` to apply the same palette to custom text.

A CLI can build its theme from a user flag, saved preference or color-selection prompt, then pass
it to its components. Themes are values scoped to each component. They do not enable color:
`ColorMode` and terminal capabilities still determine whether styling is emitted. Explicit color
methods such as `Styler.red` keep their requested color.

RGB is emitted directly when `COLORTERM` is `truecolor` or `24bit`, or `TERM` ends in `-direct`.
A `TERM` containing `256color` uses the nearest fixed xterm color cube or grayscale entry;
other terminals use the nearest standard sixteen-color entry. These fallbacks compare RGB distances;
the actual sixteen colors depend on the terminal's user-configured palette. `TERM=dumb` uses
sixteen-color depth and disables styling in automatic color mode. `--color=always` forces styling
without changing the detected depth.

For custom text, use `styler.apply("Brand", color: .rgb(120, 80, 255), styles: [.bold])`.
`Styler(stream:mode:environment:theme:)` detects depth from the supplied environment;
`Styler(isEnabled:theme:colorDepth:)` allows an explicit depth and defaults to `.trueColor`.
The RGB and indexed sequences follow the [xterm color controls](https://invisible-island.net/xterm/ctlseqs/ctlseqs.html).

Theme properties now use `TerminalColor`. Existing `.cyan`-style literals work unchanged;
variables explicitly typed as `ANSIStyle` should use `TerminalColor` when passed to a theme.
`ANSIStyle` remains available for existing text styling calls.

## Development

```bash
make check
make demo
make docc
```

`make check` runs lint, tests with the coverage gate, real-PTY tests, DocC, and Linux validation
through Docker. `make demo` opens the component menu. `make docc` documents all three products and
checks API summaries and parameters.

CI runs lint, unit tests with a 90% Swift line-coverage gate on macOS, unit and real-PTY tests on
Linux (Swift 6.2.4 and 6.4.1), and builds the DocC site, which is published to
[GitHub Pages](https://maniramezan.github.io/SwiftyTerminal/) from `main`. Dependabot updates Swift
packages and GitHub Actions weekly.

### Performance checks

Run `make benchmark > /tmp/terminal-baseline.json` to save a local baseline outside version control.
Run `make benchmark BASELINE=/tmp/terminal-baseline.json` on the same machine after a change.
Use a quiet machine and repeat unexpected results. Comparison fails if an output checksum changes
or a median takes over 50% longer. Refresh the baseline after intentional output changes.

Each release benchmark warms up once and reports the median of five samples in milliseconds.
The workloads render a 10,000-row ASCII table, edit a filter over 10,000 options, and perform
100 moves and redraws with and without a filter. Timings exclude terminal I/O.
