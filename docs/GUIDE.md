# Scratch — User Guide

A floating Mac scratchpad. Hit **⌥A** from anywhere → window appears → type → hit ⌥A again to dismiss. That's the whole loop.

## The cardinal rule

> Empty notes auto-delete the moment you leave them.

Don't worry about cleaning up. Don't worry about organizing. If you typed nothing, nothing remains.

---

## Keyboard shortcuts

### Navigation
| Shortcut | What it does |
|---|---|
| `⌥A` | Show / hide the window from any app |
| `⌘[` | Older note |
| `⌘]` | Newer note (past the newest → creates a new one) |
| `⌘1` | Jump to the newest note |
| `⌘⇧1` | Promote current note to the front |
| `⌘N` | New note |
| `⌘D` | Delete current note (asks first if it has content) |
| `⌘F` | Search across all notes |
| `Esc` | Close the search overlay |

Two-finger trackpad swipe also pages between notes — left = older, right = newer.

### Editing
| Shortcut | What it does |
|---|---|
| `⌘C` / `⌘X` / `⌘V` | Copy / Cut / Paste |
| `⌘⇧V` | Paste as plain text |
| `⌘A` | Select all |
| `⌘Z` / `⌘⇧Z` | Undo / Redo |

Voice input (Wispr Flow, Apple Dictation) writes into Scratch the same as any other Mac app — just bring up the panel and start dictating.

---

## Note modes

The first line determines what kind of note this is. Type one of these words on line 1 and the note transforms. Add `: title` to give it a label.

### `math` — calculator with prose

```
math: trip budget

hotel 3 nights 120 =          → 360
flights =                      (just a label, ignored)
total 360 + 280 =              → 640
100 + 15% =                    → 115
50% of 200 =                   → 100
```

Any line ending in `=` is evaluated. **Words are ignored, numbers are extracted.** With no operator, juxtaposed numbers multiply (`3 nights 120` → `3 × 120`).

**Arithmetic English:** Scratch reads simple math phrases between numbers.

| You write | What it computes |
|---|---|
| `if I have 4 apples and give away 2 =` | `4 - 2 = 2` |
| `start at 100 then add 50 =` | works via `+` if you typed it |
| `200 minus 50 =` | `200 - 50 = 150` |
| `15 multiplied by 8 =` | `15 × 8 = 120` |
| `60 divided by 4 =` | `60 ÷ 4 = 15` |

Recognized phrases:
- **subtract:** give away / spend / spent / lose / lost / remove / minus / less / without / left with
- **add:** plus / add / added / more / additional
- **multiply:** times / multiplied by / multiply by
- **divide:** divided by / per / over / split between

Anything else falls back to multiplication, so descriptive math like `Hotel 3 nights 120` still works.

### `list` — checklist

```
list: today

# Morning
buy milk /x
ship the PR
reply to sarah
// remember: dentist at 4
```

- Every non-empty line gets a `○` checkbox.
- Type `/x` at the **end** of any line to check it. The `/x` disappears visually; the line strikes through and the box fills.
- Lines starting with `//` are comments (dimmed, no checkbox).
- Lines starting with `#`, `##`, `###` are headings (no checkbox, larger).

### `count`, `sum`, `avg` — quick stats

| Mode | What appears in the footer |
|---|---|
| `count` | Items / Words / Lines |
| `sum` | Sum of every number in the note |
| `avg` | Average of every number in the note |

Comments (`//`) and the keyword line are excluded from the totals.

### `code` — monospace mode

```
code: py
def hello():
    print("hi")
```

Switches the editor to a monospaced font. (Syntax highlighting is on the roadmap.)

### Anything else — plain text

If line 1 isn't a recognized keyword, it's just a plain note.

---

## Inline markdown

These render across all modes:

| Syntax | Looks like |
|---|---|
| `**bold**` | **bold** (markers stay, dimmed) |
| `~~strike~~` | ~~strike~~ |
| `__under__` | underlined |
| `# H1` / `## H2` / `### H3` | headings (larger, semibold) |
| `// comment` | dimmed line, ignored by sum/avg/count |

---

## Where notes live

```
~/Library/Application Support/Scratch/notes.json
```

Local only. No cloud, no sync, no telemetry. Back up that file if you want backups.

---

## Tips

- **Voice dictation:** Bring up the panel with ⌥A, then start your dictation app — it'll type into the focused editor. Wispr Flow, Apple Dictation, MacWhisper all work.
- **Quick math from anywhere:** ⌥A, type `math` + Enter, do your sum, hit ⌘C on the answer line, ⌥A to dismiss. No app switch.
- **Ephemeral by default:** If you start a note and then navigate away (⌘[, ⌘], swipe, search-and-pick) without typing anything, it vanishes. No need to delete.
- **Keep something:** If you do want to save a note out, ⌘C the body and paste into Obsidian / Bear / Apple Notes. (One-click export is on the roadmap.)
