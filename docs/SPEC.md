# Antinote — Exhaustive UX/UI Spec for Claude Code

This document describes ~90% of Antinote's features with enough fidelity for Claude Code
to reproduce the app. Read every section before writing a single line of code.

---

## 0. Philosophy & Core Mental Model

Antinote is a **temporary scratchpad**, not a note archive. The entire UX is built around
one idea: **minimize the time between "I have a thought" and "it is captured"**. Everything
that adds friction — app-switching, formatting, organizing, naming files — is ruthlessly
removed.

The app is **not** a competitor to Obsidian, Bear, or Apple Notes. It is a
companion that lives upstream of them. The user thinks → Antinote captures → the user
exports if it matters.

---

## 1. App Shell & Window

### 1.1 Window Dimensions & Feel

- Default window: ~320–360px wide, ~480–520px tall. Feels like a large sticky note or
  index card.
- Window has **no native macOS title bar**. The top edge has a very thin custom drag
  region (~24px) that lets the user reposition the window. This strip is mostly
  transparent/invisible — it blends with the note background.
- Window has **rounded corners** (macOS-native, ~12px radius). No resize handles visible
  by default (the user CAN resize but the handles are subtle).
- **No toolbar**. No sidebar. No tab bar. Just a text area and a slim bottom bar.
- The window feels like **paper on screen** — the body background is off-white
  (or themed), not #FFFFFF. Slightly warm.

### 1.2 Background / Paper Types

The note body can render one of 5 paper textures (user-chosen in Settings > Visuals):

| Type       | Visual Description |
|------------|--------------------|
| Blank       | Solid color, no lines. Like blank paper. |
| Lines       | Faint horizontal ruled lines, like a legal pad. ~24–28px apart. |
| Dots        | Light dot grid, like a Leuchtturm1917 dotted notebook. |
| Small Grid  | Fine graph-paper grid. ~12px squares. |
| Large Grid  | Larger squares. ~24px. |

Paper opacity has 3 settings: **Subtle** (barely visible), **Clear** (visible),
**Bold** (strongly visible).

### 1.3 Bottom Bar

A ~28px strip at the very bottom of the window. Contains:

- **Left side:** Navigation dots (one dot per note, the current one highlighted). Tapping
  a dot does NOT jump to that note — the dots are visual only. There is no click-to-jump
  on dots.
- **Right side:** Action icons:
  - Search icon → opens Note Search panel
  - Export icon → triggers Quick Export
  - Settings gear → opens Settings sheet

The bottom bar uses a slightly darker/lighter shade than the note body to subtly separate
it. No heavy border — just a 1px separator line or color shift.

### 1.4 Modes of Display

The user can run Antinote in three modes (set in Settings > App):

**Dock mode** — Antinote appears as a regular app in the Dock. Cmd+Tab cycles to it.
Window behaves like a normal macOS window.

**Pseudo Menu Bar mode** — A small Antinote icon sits in the macOS menu bar. Clicking it
or pressing the global hotkey shows/hides the window. The window floats above other apps
including fullscreen spaces. This is the most popular mode.

**Traditional Menu Bar Dropdown mode (Beta)** — The window drops down directly from the
menu bar icon, like a native macOS menu. Custom width × height in Settings.

**Neither** — No dock icon, no menu bar icon. Accessible only via global hotkey or a
launcher (Spotlight/Raycast/Alfred). No system menu bar shows.

In all modes, `⌥+A` (Option+A) globally shows/hides the app regardless of what is focused.

---

## 2. Notes & Navigation

### 2.1 The Note Model

- Each "note" is a single, unbounded plain-text document.
- Notes are stored in a local SQLite database. Never synced to cloud.
- There is no concept of "folders", "tags", "notebooks", or "titles" (unless the note
  starts with a keyword that accepts an optional title).
- Notes are ordered chronologically: the most recent note is "front", older notes are
  behind it.
- By default, notes that have not been modified auto-delete. Configurable:
  **Today | 1 Week | 1 Month | 1 Year | Never**

### 2.2 Swipe Navigation

This is the primary navigation gesture.

- **Two-finger swipe left** on the note body → go to the previous (older) note
- **Two-finger swipe right** → go to the next (newer) note
- Swiping right past the most recent note → **automatically creates a new empty note**
- Swiping away from a currently empty note → **automatically deletes that empty note**

The transition animation is a horizontal slide, similar to swiping between pages.
It's fast (~150ms), not sluggish.

Keyboard equivalents:
- `⌘ + [` → previous note
- `⌘ + ]` → next note
- `⌘ + 1` → jump to the most recent (front) note
- `⌘ + Shift + 1` → promote current note to the front (makes it the newest)

### 2.3 Entering Edit Mode After Navigation

After swiping to a note, the cursor is **not** automatically placed. The note is in
"view mode". To enter edit mode:

- `↓` or `→` arrow key → places cursor at the **top** of the note
- `↑` or `←` arrow key → places cursor at the **bottom** of the note

This design is intentional: quick swipe-to-read without accidentally editing.

### 2.4 Delete Current Note

- `⌘ + D` → delete current note
- A **confirmation dialog** appears: "Delete this note? This cannot be undone." with
  **Cancel** and **Delete** buttons.
- The dialog is small and modal. After deletion, the user lands on the next available note
  (or a new empty note if none remain).
- The confirmation can be suppressed; a Terminal command re-enables it.

### 2.5 Pin to Top

- `⌘ + P` → toggles "Always on Top" for the Antinote window.
- When pinned, a small visual indicator appears (a subtle pin icon in the top-right
  corner of the window, or a highlight on the drag bar).
- When pinned, the window floats above all other windows including fullscreen apps.

---

## 3. Text Editing

### 3.1 Plain Text First

Antinote is a plain text editor at heart. There is **no rich text**. No bold toolbar,
no font picker, no color selector. The only emphasis options are Markdown-style inline
markers (rendered subtly, described in §7).

### 3.2 Paste Behavior (Critical UX)

When you paste from the clipboard:

- **All formatting is stripped.** Fonts, bold, italic, colors, font sizes from rich-text
  sources (Word, websites, Notion) are removed.
- Bullets (`•`, `–`) are stripped.
- Numbered list prefixes (`1.`, `2.`) are stripped.
- Leading and trailing whitespace on each line is stripped.
- Indentation (tabs) is stripped.

This is **automatic** and happens instantly with `⌘+V`.

`⌘+Shift+V` pastes **as-is**, bypassing all stripping. This is the "raw paste" escape
hatch.

Settings allow toggling each strip behavior individually:
- Strip leading spaces
- Strip list numbers
- Strip bullets
- Strip markdown
- Strip empty lines

### 3.3 Copy Behavior

When copying from Antinote back to clipboard:

- **Keyword lines** (e.g., the word "math" or "list" at the top of the note) are NOT
  included in the copy — only the content below is copied.
- In list notes, the check-trigger symbols (e.g., `/x`) are stripped from the copy.
- Shortened links are **always expanded** before being placed on the clipboard — the
  user always gets the full URL.
- Clicking on a math **answer/result** copies just that number to the clipboard.

`⌘+C` with nothing selected → copies the entire note content.
`⌘+C` with cursor inside a code block → copies just that code block.

### 3.4 Text Size

5 sizes: XS, S, M, L, XL. Set in Settings > Visuals.
`⌘ + +` / `⌘ + -` adjust size on the fly.

A "Double Text Size" toggle exists for accessibility/presentation use.

---

## 4. Links (Link Shrinking)

This is one of the most polished UX details in Antinote.

### 4.1 How It Works

When the user types or pastes a URL, Antinote **visually shortens** it after the cursor
leaves the URL. The displayed text becomes something like `antinote.io/user-man…` instead
of the full 200-character URL.

- The underlying data is always the **full URL** — shrinking is display-only.
- When you copy a shortened URL, the **full URL** goes to the clipboard.
- URLs shorten only after the cursor moves away from them.
- Duplicate URLs get a `[#]` suffix to disambiguate (e.g., `antinote.io/… [2]`).

### 4.2 Interactions

- `⌘ + Click` on a shortened link → opens in default browser
- `⌘ + Shift + Click` → **expands** the URL back to full visible text for editing. The
  link stays expanded until the user manually re-shortens with `⌘ + Shift + Click` again.
- `⌘ + Enter` → opens the link at the cursor position

### 4.3 Disabled Contexts

Link shortening is **disabled** inside:
- Code notes (keyword: `code`)
- Markdown code blocks (backtick fences)

Settings:
- Disable auto-shortening (On/Off)
- Disable ALL hyperlink features entirely (On/Off)

---

## 5. Keywords — The Core Power Feature

Keywords are the way Antinote becomes more than a text editor. Typing a special word on
the **very first line** of a note transforms the entire note's behavior.

**UX Flow:**
1. User opens a new note.
2. Types (for example) `math` on line 1 and presses Enter.
3. The word "math" turns **blue** (keyword color, theme-dependent — a distinct accent
   color).
4. The note is now in math mode. Subsequent lines behave differently.

### 5.1 Slash Command Discovery

Type `/` as the first character of any line (in any note) to summon a **keyword picker
popup**. The popup shows all 8 main keywords with numbered shortcuts:

```
/ ─────────────────────
  1. list
  2. math
  3. sum
  4. avg
  5. count
  6. code
  7. timer
  8. paste
─────────────────────
```

Pressing the number next to a keyword inserts it and dismisses the popup.
If the note already has a keyword, it is replaced.

### 5.2 Optional Titles with Keywords

Any keyword accepts a title after a colon:

```
list: Today's Tasks
math: Trip Budget
code: py
```

The title is displayed alongside the keyword (the keyword is blue/accent, the colon and
title are in the normal text color). The title is **included** when copying/exporting.

### 5.3 Customizable Keywords

In Settings > Keywords, every keyword can be remapped to any word. For example:
- "list" → "todo" or "tasks"
- "math" → "calc"
- Multiple keywords can activate the same function.

The main keyword (shown in the slash command) is the "primary" one.

---

## 6. List Mode

**Keyword:** `list` (or custom)

### 6.1 Behavior

- Every non-empty line below the keyword becomes a **checklist item** with a small
  empty checkbox at the left.
- The checkbox is styled subtly — a small `○` or `□` glyph, not a native macOS checkbox.
- New lines automatically become new checklist items.

### 6.2 Checking Items Off

Type the **check trigger** (default: `/x`) at the **end** of any line to check it.

The `/x` characters **disappear visually** — the line shows only the item text, now with
a strikethrough style and the checkbox filled/checked. The `/x` exists in the data but
is hidden by the renderer.

Checked items do NOT move to the bottom or reorder.

Check trigger is customizable in Settings (e.g., `/done`, `xx`, etc.).

### 6.3 Comments and Headings in Lists

- Starting a line with `//` → makes it a **comment**. The line is displayed in a dimmer
  color and is NOT counted as a checklist item (no checkbox rendered). Comments are
  stripped from copy/export by default.
- Starting a line with `#`, `##`, or `###` → makes it a heading. No checkbox rendered.
  Font size increases proportionally.

### 6.4 Copy Behavior in Lists

Check triggers (e.g., `/x`) are stripped when copying. The user gets clean list text
without markup artifacts.

---

## 7. Math Mode

**Keyword:** `math` (or custom)

### 7.1 Core Calculation Behavior

After the `math` keyword on line 1, any line ending with `=` is treated as a calculation
expression. The result appears **inline to the right of the `=`** in an accent/answer
color (lighter shade or a distinct color from the keyword color).

Example rendering:
```
math: Trip Budget

Hotel 3 nights 120 =  360
Flights =  280
Total 360 + 280 =  640
```

The answer color is distinct (e.g., a muted blue or green) so results are visually
scannable without the eye picking up the expression.

### 7.2 Natural Language Stripping

Non-numeric characters, words, and punctuation are **stripped** before calculation.
`Hotel 3 nights 120 =` becomes `3 * 120 = 360` conceptually. Words are ignored.

This is the "descriptive math" UX — you write **human-readable context** alongside the
numbers, and Antinote figures out the math.

### 7.3 Supported Operators

`+`, `-`, `*`, `x`, `X`, `/`, `÷`, `^`, `**`, `(`, `)`

Percentage:
- `100 + 15% =` → `115`
- `50% of 200 =` → `100`

Advanced:
- `!` (factorial), `!!` (double factorial)
- `√16`, `∛8`
- `sqrt(16)`, `log(355)`, `log2(355)`
- `ceil(12.256)`, `floor(12.256)`

### 7.4 Currency Conversions

Inside a math note, on any line:
```
10 USD to JPY = 1,492.84 JPY
```

The conversion result appears inline after `=`. Rates updated daily.

Currency symbol shortcuts:
- `$10 to JPY =` (uses primary currency, defaults to USD)
- `$10 =` (converts primary → secondary with no explicit target)

Supports 100+ currency codes including major crypto (BTC, ETH, etc.).

Settings:
- Primary currency symbol (from a list: $, €, £, ¥, ₹, ₽, ₩, ₺, ₫, ฿...)
- Primary currency code
- Secondary currency code
- Custom currency rates (manual override, e.g., NTD:30.23)
- Update daily (On/Off)

### 7.5 Measurement Conversions

```
10" to cm = 25.40 cm
5 kg to lbs = 11.02 lbs
100°F to C = 37.78°C
```

Supports: distance, area, volume, mass, temperature (see full list in user manual).

### 7.6 Variables

In math mode, you can define named variables:

```
math: Party Planning

number of guests : 9
drinks per guest : 3
total drinks : number of guests * drinks per guest = 27.00
```

Format: `variable name : value` (with a space-colon-space separator).

- Variable names can contain spaces.
- Updating a variable's value **instantly recalculates** every expression using it.
- **Autocomplete:** Start typing 3+ characters that match a variable name → a small
  autocomplete popup appears.
  - If one match: `Tab` accepts.
  - If multiple matches: `Tab` selects first, number keys select others.

Variables can also store conversion results (the numeric part only, not the unit).

### 7.7 Comments in Math Mode

`//` at the start of a line → comment. Not included in calculation.

---

## 8. Sum Mode

**Keyword:** `sum`

- Antinote scans the entire note for numbers (all non-numeric characters stripped).
- Displays a running **total** at the bottom of the note or in the bottom bar.
- Comments (`//` lines) excluded.
- Fractions not supported.

---

## 9. Average Mode

**Keyword:** `avg`

Same as Sum but shows the average of all found numbers.

---

## 10. Count Mode

**Keyword:** `count`

Displays (in the bottom bar or at the bottom of the note):
- **Item count**: every non-empty line (excluding line 1)
- **Word count**
- **Line count**
- **Reading Ease score** (Flesch or similar formula — displayed as a score with a label
  like "Easy", "Standard", "Difficult")

`//` lines excluded.

---

## 11. Code Mode

**Keyword:** `code` (optionally `code: py`, `code: js`, `code: sql`, etc.)

### 11.1 Behavior

- The note body switches to a **monospace font** (distinct from the normal note font).
- Syntax highlighting is applied if a language is specified after the colon.
- If no language specified, the default language in Settings > Misc is used.
- The syntax highlighting **theme** is separately configurable in Settings > Misc
  (dark/light code themes).

### 11.2 Disabled Features in Code Mode

- Indent stripping on paste is **disabled**.
- All hyperlink features (link shortening) are **disabled**.

### 11.3 Copy Behavior

`⌘ + C` with cursor inside a code block → copies the **entire code block**, not just
the cursor line.

---

## 12. Timer

Timer is different from other keywords: **it can be activated on any new line, not just
line 1**. This means you can have a note with text AND a timer running at the bottom.

### 12.1 Timer Commands (typed on a new line)

| Command         | Behavior                                     |
|-----------------|----------------------------------------------|
| `timer`         | Starts a stopwatch (counts up)               |
| `timer 3.5`     | Countdown: 3.5 minutes                       |
| `timer 3:30`    | Countdown: 3 minutes 30 seconds              |
| `timer 5: Do laundry` | Countdown 5 min with label "Do laundry" |
| `timer 5 1`     | Pomodoro: 5 min work, 1 min break            |
| `timer pomo`    | Standard Pomodoro: 25 min work, 5 min break  |
| `timer p`       | Pause / Resume current timer                 |
| `timer r`       | Restart current timer                        |
| `timer s` or `timer 0` | Stop timer                           |

### 12.2 Timer Display

When a timer is running, it **replaces the typed timer command** on that line with a live
digital clock display. The elapsed/remaining time ticks in real-time.

- Click the timer → pause/resume
- Double-click the timer → stop
- `Esc` while timer is running → stops timer

### 12.3 Alerts & Notifications

Settings for what happens when a countdown ends:
- Show macOS notification (On/Off)
- Full-screen takeover alert (On/Off) — a modal covers the screen
- Play sound (On/Off) + volume (0–100%)

For Pomodoro, separate settings for work-end vs. break-end.

### 12.4 Menu Bar Integration

Setting: Show remaining time in the menu bar icon area when a countdown is running.

---

## 13. Screenshot to Text (OCR)

**Activation:** Drag OR paste an image file (JPG, JPEG, PNG, static GIF) into the Antinote
window.

**Behavior:**
1. The image is dropped anywhere on the note.
2. Antinote runs **Apple Vision OCR** on the image (100% on-device, no internet).
3. The extracted text is inserted into the note as plain text, replacing (or appending
   after) any existing content.
4. The original image is NOT embedded — only the extracted text remains.

The UX is instantaneous for most screenshots. For complex images it may take ~1–2 seconds.

---

## 14. AutoPaste Mode

**Activation:** Type `paste` on any new line and press Enter.

### 14.1 Behavior

- Antinote enters **AutoPaste mode**. A subtle visual indicator shows this is active
  (a blinking or pulsing "paste" icon, possibly in the bottom bar).
- **Every time the user copies something to the clipboard** (from any app), it is
  automatically pasted into the current Antinote note as plain text on a new line.
- This eliminates the ⌘+Tab → ⌘+V loop when collecting multiple items.

### 14.2 Delimiter

By default, each auto-pasted item is separated by a **newline**.

Custom delimiter syntax: `paste(, )` → items separated by `, `
Or: `paste( | )` → items separated by ` | `

### 14.3 Deactivation

- Press `Esc`
- Type `paste` again on any new line
- Click the blinking AutoPaste indicator icon

---

## 15. Search

`⌘ + F` → Opens a **Search panel** inside the Antinote window (not a separate window).

### 15.1 Panel UI

The search panel slides in from the top or appears as an overlay at the top of the note
area. It contains:
- A text input field (focused immediately on open)
- Results list: each matching note shown as a snippet with the matching text highlighted

### 15.2 Behavior

- With the search field empty → all notes are shown in the list
- As the user types → only notes containing the search term are shown
- `↑` / `↓` → navigate through results
- `Enter` on a result → **promotes** that note to the front and closes search
- `Esc` → closes search panel

---

## 16. Find and Replace

`⌘ + Shift + F` → Opens a **Find and Replace panel** for the current note only.

### 16.1 Panel UI

Two input rows:
- **Find:** text field + match mode selector + Aa (case-sensitive toggle)
- **Replace:** text field + Replace button + Replace All button

Match modes (selector/dropdown):
- Contains
- Matches Word
- Starts With
- Ends With
- Regex

### 16.2 Navigation

- `Enter` in find field → next match (highlighted inline in the note)
- `Shift + Enter` in find field → previous match
- `Tab` in find field → jumps to replace field
- `Enter` in replace field → replace current match
- `Shift + Enter` in replace field → replace all
- `Esc` → close panel

When Find and Replace is open, all shortened links are **temporarily expanded** so they
can be found/replaced.

---

## 17. Simple Markdown

Antinote is NOT a markdown editor. These are thin display enhancements only.

| Syntax          | Renders As        |
|-----------------|-------------------|
| `# Heading 1`   | Larger bold text  |
| `## Heading 2`  | Medium bold text  |
| `### Heading 3` | Slightly larger   |
| `**bold**`      | Bold              |
| `*italic*`      | Italic            |
| `~~strike~~`    | Strikethrough     |
| `__underline__` | Underline         |
| `//`            | Comment (dimmed, excluded from copy/calc) |

`⌘ + /` → toggle comment for current or selected lines.

---

## 18. Export

### 18.1 Quick Export

`⌘ + S` → executes the Quick Export action.

Default destination: plain text `.txt` file. User can change the Quick Export destination
in Settings to:
- Plain Text (.txt)
- Markdown (.md)
- Obsidian
- Bear
- Apple Notes

### 18.2 Export Destinations in Detail

**Plain Text:** saves a `.txt` file. macOS Save dialog.
**Markdown:** saves a `.md` file. macOS Save dialog.

**Obsidian:** Uses Obsidian's URL scheme to create a new note. In Settings, specify
which Vault to use.

**Bear:** Uses Bear's URL scheme to create a new note.

**Apple Notes:** Uses an Apple Shortcut (downloadable from antinote.io or from within
Settings). The Shortcut opens Apple Notes with the content pre-filled and auto-closes.

**Custom (URL scheme):** Power-user export to any URL-scheme-capable app. Template
variables: `{CONTENT}`, `{TITLE}`, `{DATE}`.

### 18.3 Export UI

From the bottom-bar export icon, a **small popover** appears with all export options as
a vertical list. Each option has an icon + label. Clicking one executes that export.

Settings for export:
- Omit keyword line in exported notes (On/Off)
- Use first line as title (On/Off)

### 18.4 Export All Notes

Settings > Notes → "Export All Notes" button → exports every note as a `.zip` of `.txt`
files.

---

## 19. Themes & Visual Customization

### 19.1 Color Themes

14 built-in themes. Each theme has a name (inspired by movies, anime, aesthetics):
- Mononoke, Gundam, Tokyo Drift, Vendetta, Piccolo, A24, Brave, Agrabah, etc.

Each theme defines:
- Background color (the "paper" color)
- Text color
- Keyword/accent color (blue-ish, used for keywords)
- Answer color (for math results)
- Comment color (dimmed)
- Link color
- Heading colors

Two separate theme slots: **Light Mode theme** and **Dark Mode theme**. The UI shows
Sun ☀ and Moon 🌙 icons next to the theme grid to switch between selecting for light vs.
dark.

Themes change automatically based on macOS system appearance.

### 19.2 Translucent Mode (macOS 15+ Beta)

Settings > Visuals → enable Translucent Mode.

The note background becomes translucent, blending with whatever is behind the window
(using macOS's native material). Opacity is adjustable from 0% to 90%.

Note: Translucence is tied to system light/dark mode. Using a light theme in dark mode
looks bad.

### 19.3 Community Themes & Theme Maker

- Users can create custom themes using the **Theme Maker** at antinote.io/theme-maker
  (a web tool). Output is a JSON file.
- Placing the JSON in a special folder (Settings > Visuals → "Open Theme Folder") and
  clicking "Reload Custom Themes" loads the theme.
- Community themes available on GitHub.

### 19.4 Font & Text Size

- Custom monospace font for code mode.
- Text Size: XS, S, M, L, XL via settings or `⌘ +` / `⌘ -`.
- Double Text Size toggle (2× current size) for accessibility.

---

## 20. Notes Management

### 20.1 New Note on Launch

Settings: Create a new note on launch (On/Off).

### 20.2 Auto-Fresh Note on Window Close

Settings: "Start a new note if window has been closed for: Always | 3 mins | 30 mins |
1 hour | 1 day | Never."

If the window was closed for longer than the threshold, reopening starts with a fresh note.

### 20.3 Expiring Notes

Auto-delete notes not modified since: Today | 1 Week | 1 Month | 1 Year | Never.

### 20.4 Auto-Backup

Every 3 hours (configurable), Antinote saves a backup of the entire notes SQLite database.
Keeps the most recent 12 backups (configurable).

Settings:
- Backup frequency: 10 mins | 30 mins | 1 hr | 3 hrs | 12 hrs | 1 day | 3 days | 1 week
  | 1 month | Never
- Number of backups to keep: numeric input

A button in Settings > Notes opens the folder containing backups.

Restoring: Quit Antinote → rename backup file to `notes.sqlite3` → reopen Antinote.

---

## 21. Settings UI

Settings is a **sheet modal** (slides up from the bottom of the window or appears as a
floating panel — NOT a separate window). It is organized into sections/tabs:

| Tab       | Contains |
|-----------|---------|
| Visuals   | Themes, paper type, text size, translucency |
| Keywords  | Remap all keywords |
| Notes     | Expiry, backup, new-note behavior |
| Export    | Quick export destination, export options |
| App       | Dock/menu mode, autoclose, hotkey |
| Misc      | Code highlight theme, default language, significant digits |
| Privacy   | Analytics toggle (as of v1.1.7, no usage data collected) |
| Updates   | Auto-check, auto-install |

Settings feel instant — no "Apply" or "Save" button. Every change is applied immediately
(like iOS Settings).

---

## 22. URL Schemes (Power User)

Antinote registers the `antinote://` URL scheme. Examples:

```
antinote://                                       → open Antinote
antinote://x-callback-url/createNote?content=...  → create new note with content
antinote://x-callback-url/appendToCurrent?content=... → append to current note
antinote://x-callback-url/overwriteCurrent?content=... → replace current note
antinote://x-callback-url/togglePin               → toggle pinned status
antinote://x-callback-url/hotkey                  → trigger show/hide
antinote://x-callback-url/search?searchTerm=...&x-success=callback
```

All parameter values must be percent-encoded.

---

## 23. Keyboard Shortcuts Summary

| Shortcut               | Action |
|------------------------|--------|
| `⌥ + A`               | Global show/hide (works from any app) |
| `⌘ + [`               | Previous note |
| `⌘ + ]`               | Next note |
| `⌘ + 1`               | Jump to most recent note |
| `⌘ + Shift + 1`       | Promote current note to front |
| `⌘ + D`               | Delete current note |
| `⌘ + P`               | Pin/unpin window |
| `⌘ + W`               | Close window |
| `⌘ + O`               | Hide/show (when Antinote focused) |
| `⌘ + F`               | Search notes |
| `⌘ + Shift + F`       | Find and replace in note |
| `⌘ + S`               | Quick export |
| `⌘ + /`               | Toggle comment on current/selected lines |
| `⌘ + V`               | Paste (stripped) |
| `⌘ + Shift + V`       | Paste as-is |
| `⌘ + Click` (link)    | Open link in browser |
| `⌘ + Shift + Click` (link) | Expand/shrink link |
| `⌘ + Enter`           | Open link at cursor |
| `⌘ + +`               | Increase text size |
| `⌘ + -`               | Decrease text size |
| `↓` or `→` (after swipe) | Enter note at top |
| `↑` or `←` (after swipe) | Enter note at bottom |
| `Esc` (timer running) | Stop timer |
| `Esc` (search open)   | Close search |
| `Esc` (AutoPaste)     | Exit AutoPaste mode |

---

## 24. Micro-Interaction Details

These are the things that make the app feel "alive" and premium:

1. **Keyword color change:** The moment you finish typing "math" and press Enter, the
   word instantly shifts to the accent color. No delay, no animation needed — the
   color snap itself is the feedback.

2. **Check trigger invisibility:** The `/x` literally disappears from view when typed,
   replaced by a checked state on the item. The input feels magical.

3. **Timer tick:** The timer updates every second in the same position as the typed
   command. The text goes from `timer 5` to a live `04:59` counting down.

4. **Link shrink animation:** When the cursor leaves a URL, it smoothly collapses to the
   shortened form. This should use a subtle width-transition (~80ms) — not a jarring
   jump.

5. **Swipe resistance:** When swiping past the last note (to create a new one), there's
   a subtle elastic/bounce resistance before the new note slides in.

6. **Empty note auto-delete on swipe:** No confirmation, no dialog. Swiping away from
   an empty note just makes it vanish. Clean.

7. **Math answer inline flash:** When a result changes (because a variable was updated),
   the answer briefly flashes/highlights to draw attention.

8. **AutoPaste blink:** The AutoPaste indicator pulses gently. Not distracting, but
   visible — communicates "I'm watching your clipboard."

9. **Bottom bar note count:** If enabled, shows `Note 3 of 7` or just the dot indicators.

---

## 25. What is INTENTIONALLY Absent

For Claude Code: do NOT add these — they break the philosophy.

- No cloud sync
- No tags or folders
- No rich text toolbar
- No image embedding (OCR converts images to text; images are not stored)
- No collaboration features
- No markdown preview mode (only inline rendering of minimal markdown)
- No attachment support beyond OCR
- No note templates
- No AI features
- No reminders/alerts beyond the timer
- No Cmd+Z undo history beyond normal OS text undo
