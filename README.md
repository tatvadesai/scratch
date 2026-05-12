# Scratch

A tiny floating-note Mac app, hand-built as a personal alternative to [Antinote](https://antinote.io).

## Run it

```sh
swift run
```

The panel appears centered with a `✎` icon in the menu bar. Press **⌥ + A** from anywhere to toggle it.

## Features

### Multi-note
- Sidebar list, most-recently-updated first
- **⌘N** new note · **⌘D** delete · **⌘[** prev · **⌘]** next
- **⌘F** focus search; live-filters the sidebar by content

### Math mode
Lines starting with `=` are evaluated. Variables work too — assign with `name = expr` (no leading `=`), then reference by name.

```
budget = 5000
= budget * 0.15
= 100 + 15%
= (200 - 50%) / 3
```

### Checklists
Type `[ ]` at the start of a line. Toggles render in a Tasks panel that flips the source text when clicked.

```
[ ] groceries
[x] book flight
[ ] reply to sarah
```

## Storage

Notes live in `~/Library/Application Support/Scratch/notes.json`. Local only, no cloud.

## Roadmap

- Migrate JSON → SQLite/SwiftData
- More math: units, currency
- More modes: `count`, `code` (syntax highlighting)
- Themes
- Export to Obsidian/Bear/Apple Notes via URL schemes
- Graduate to a proper Xcode project + signed `.app`

## Layout

```
Sources/Scratch/
├── main.swift           # entry
├── AppDelegate.swift    # lifecycle, menu bar, wiring
├── FloatingPanel.swift  # NSPanel subclass
├── GlobalHotKey.swift   # Carbon hotkey registration
├── NoteStore.swift      # multi-note model + JSON persistence
├── MathEngine.swift     # = line evaluator (percentages, variables)
├── Checklist.swift      # [ ]/[x] parsing + toggle
└── ContentView.swift    # SwiftUI sidebar + editor
```
