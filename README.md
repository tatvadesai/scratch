# Scratch

A free, open-source floating scratchpad for macOS. Minimal, keyboard-driven, local-first.

Inspired by [Antinote](https://antinote.io) — built for people who want the same thing without the $5.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-black) ![Swift](https://img.shields.io/badge/Swift-5.9-orange) ![License: MIT](https://img.shields.io/badge/License-MIT-blue)

---

## Install

**Build from source** (requires Xcode Command Line Tools):

```sh
git clone https://github.com/tatvadesai/scratch.git
cd scratch
bash build_app.sh
```

Then drag `Scratch.app` to `/Applications`.

Or just run in dev mode:

```sh
swift run
```

---

## Usage

- **⌥A** — show / hide from anywhere
- **⌘N** — new note
- **⌘D** — delete current note
- **⌘[ / ⌘]** — older / newer note
- **⌘F** — search across all notes
- **⌘1** — jump to most recent note

The `✎` icon lives in your menu bar. Toggle **Launch at Login** from there.

---

## Modes

Start a note with a keyword on line 1 to activate a mode:

### `math`
```
math: trip budget
flights = 12000
hotel = 4500
= flights + hotel
= (flights + hotel) * 1.18
```
Inline `=` lines evaluate as you type. Supports `+`, `-`, `*`, `/`, `%`, and named variables.

### `list`
```
list: groceries
eggs
milk
coffee /x
```
Items with `/x` at the end are checked off. Renders a live checklist.

### `count` / `sum` / `avg`
```
count: words written today
Morning pages
Blog draft
Email responses
```
Footer shows live item count, word count, and line count.

---

## Storage

Notes are saved to `~/Library/Application Support/Scratch/notes.json`. Nothing leaves your machine.

---

## Design

Uses [Flexoki](https://stephango.com/flexoki) by Steph Ango — a warm ink-on-paper palette. Adapts to system light/dark mode automatically.

---

## Contributing

PRs welcome. The codebase is small and intentionally simple.

```
Sources/Scratch/
├── main.swift           entry point
├── AppDelegate.swift    lifecycle, menu bar, hotkey wiring
├── FloatingPanel.swift  NSPanel subclass (always-on-top, chromeless)
├── GlobalHotKey.swift   Carbon-based global hotkey
├── NoteStore.swift      note model + JSON persistence
├── MathEngine.swift     = line evaluator (variables, percentages)
├── NoteMode.swift       keyword detection (math / list / count / sum / avg)
├── EditorView.swift     NSTextView wrapper with inline rendering
├── ContentView.swift    SwiftUI layout + search overlay
└── Theme.swift          Flexoki light/dark palette
```

---

## License

MIT
