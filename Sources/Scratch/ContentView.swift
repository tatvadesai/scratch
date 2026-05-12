import SwiftUI

struct ContentView: View {
    @ObservedObject var store: NoteStore
    @State private var searchOpen = false
    @FocusState private var searchFocused: Bool

    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 0) {
                detail
                BottomBar(
                    total: store.filteredNotes.count,
                    position: store.currentPosition,
                    onSearch: openSearch,
                    onNew: { store.newNote() }
                )
            }

            if searchOpen {
                SearchOverlay(
                    store: store,
                    focused: $searchFocused,
                    onClose: closeSearch
                )
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .frame(minWidth: 360, minHeight: 380)
        .background(.ultraThinMaterial)
        .background(hiddenShortcuts)
        .animation(.easeOut(duration: 0.15), value: searchOpen)
    }

    // MARK: - Detail

    @ViewBuilder
    private var detail: some View {
        if let current = store.current {
            NoteDetail(
                note: current,
                onChange: { store.updateCurrent(body: $0) },
                onSwipeOlder: { store.goOlder() },
                onSwipeNewer: { store.goNewer() }
            )
            .id(current.id)
        } else {
            Text("No note").foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Search

    private func openSearch() {
        searchOpen = true
        DispatchQueue.main.async { searchFocused = true }
    }

    private func closeSearch() {
        searchOpen = false
        store.search = ""
    }

    // MARK: - Keyboard shortcuts

    private var hiddenShortcuts: some View {
        VStack {
            Button("New") { store.newNote() }.keyboardShortcut("n", modifiers: .command)
            Button("Delete") { store.deleteCurrent() }.keyboardShortcut("d", modifiers: .command)
            Button("Older") { store.goOlder() }.keyboardShortcut("[", modifiers: .command)
            Button("Newer") { store.goNewer() }.keyboardShortcut("]", modifiers: .command)
            Button("Newest") { store.jumpToNewest() }.keyboardShortcut("1", modifiers: .command)
            Button("Promote") { store.promoteCurrent() }.keyboardShortcut("1", modifiers: [.command, .shift])
            Button("Find") { searchOpen ? closeSearch() : openSearch() }
                .keyboardShortcut("f", modifiers: .command)
            Button("Esc") { if searchOpen { closeSearch() } }
                .keyboardShortcut(.cancelAction)
        }
        .opacity(0)
        .frame(width: 0, height: 0)
    }
}

// MARK: - Bottom bar

private struct BottomBar: View {
    let total: Int
    let position: Int
    let onSearch: () -> Void
    let onNew: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            DotIndicator(total: total, position: position)
            Spacer()
            Button(action: onSearch) {
                Image(systemName: "magnifyingglass")
            }
            .buttonStyle(.plain)
            .help("Search (⌘F)")

            Button(action: onNew) {
                Image(systemName: "plus")
            }
            .buttonStyle(.plain)
            .help("New (⌘N)")
        }
        .font(.system(size: 12))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 12)
        .frame(height: 28)
        .background(.background.opacity(0.35))
        .overlay(Divider(), alignment: .top)
    }
}

private struct DotIndicator: View {
    let total: Int
    let position: Int

    private let maxDots = 9
    private let dotSize: CGFloat = 5

    var body: some View {
        if total > maxDots {
            Text("\(position + 1) / \(total)")
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)
        } else {
            HStack(spacing: 5) {
                ForEach(0..<total, id: \.self) { idx in
                    Circle()
                        .fill(idx == position ? Color.primary.opacity(0.7) : Color.secondary.opacity(0.35))
                        .frame(width: dotSize, height: dotSize)
                }
            }
        }
    }
}

// MARK: - Search overlay

private struct SearchOverlay: View {
    @ObservedObject var store: NoteStore
    @FocusState.Binding var focused: Bool
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Search notes", text: $store.search)
                    .textFieldStyle(.plain)
                    .focused($focused)
                    .onSubmit { selectFirst() }
                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Divider()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(store.filteredNotes) { note in
                        ResultRow(note: note, query: store.search)
                            .contentShape(Rectangle())
                            .onTapGesture { select(note) }
                    }
                    if store.filteredNotes.isEmpty {
                        Text("No matches")
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 16)
                    }
                }
            }
            .frame(maxHeight: 240)
        }
        .background(.regularMaterial)
        .overlay(Divider(), alignment: .bottom)
    }

    private func selectFirst() {
        if let first = store.filteredNotes.first {
            select(first)
        }
    }

    private func select(_ note: Note) {
        store.select(note.id)
        onClose()
    }
}

private struct ResultRow: View {
    let note: Note
    let query: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(note.title).font(.system(size: 13, weight: .medium)).lineLimit(1)
            if !query.isEmpty, let snippet = snippet() {
                Text(snippet)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            } else {
                Text(note.updatedAt.formatted(.relative(presentation: .named)))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func snippet() -> String? {
        let q = query.lowercased()
        guard let range = note.body.lowercased().range(of: q) else { return nil }
        let lower = note.body.index(range.lowerBound, offsetBy: -min(20, note.body.distance(from: note.body.startIndex, to: range.lowerBound)), limitedBy: note.body.startIndex) ?? note.body.startIndex
        let upper = note.body.index(range.upperBound, offsetBy: 30, limitedBy: note.body.endIndex) ?? note.body.endIndex
        return "…" + note.body[lower..<upper].replacingOccurrences(of: "\n", with: " ") + "…"
    }
}

// MARK: - Detail (editor + mode footer)

private struct NoteDetail: View {
    let note: Note
    let onChange: (String) -> Void
    let onSwipeOlder: () -> Void
    let onSwipeNewer: () -> Void

    @State private var draft: String = ""

    private var detection: (mode: NoteMode, span: NoteMode.LineSpan?) {
        NoteMode.detect(in: draft)
    }

    private var mathAnswers: [Int: String] {
        guard case .math = detection.mode else { return [:] }
        var out: [Int: String] = [:]
        for r in MathEngine.evaluate(draft, skipFirstLine: true) {
            if let v = r.value { out[r.line] = v }
        }
        return out
    }

    private var checklistLines: Set<Int> {
        guard case .list = detection.mode else { return [] }
        var result: Set<Int> = []
        for (i, raw) in draft.components(separatedBy: "\n").enumerated() where i > 0 {
            let t = raw.trimmingCharacters(in: .whitespaces)
            if t.isEmpty { continue }
            if t.hasPrefix("//") { continue }
            if t.hasPrefix("#") { continue }
            result.insert(i)
        }
        return result
    }

    private var checkedLines: Set<Int> {
        guard case .list = detection.mode else { return [] }
        var out: Set<Int> = []
        for (i, raw) in draft.components(separatedBy: "\n").enumerated() where checklistLines.contains(i) {
            let t = raw.trimmingCharacters(in: .whitespaces)
            if t.hasSuffix("/x") || t.hasSuffix("/X") { out.insert(i) }
        }
        return out
    }

    var body: some View {
        VStack(spacing: 0) {
            EditorView(
                text: Binding(get: { draft }, set: { new in
                    draft = new
                    onChange(new)
                }),
                mode: detection.mode,
                modeSpan: detection.span,
                mathAnswers: mathAnswers,
                checklistLines: checklistLines,
                checkedLines: checkedLines,
                onSwipeOlder: onSwipeOlder,
                onSwipeNewer: onSwipeNewer
            )
            .onAppear { draft = note.body }
            .onChange(of: note.body) { _, new in
                if new != draft { draft = new }
            }

            footer
        }
    }

    @ViewBuilder
    private var footer: some View {
        switch detection.mode {
        case .count:
            countFooter
        case .sum:
            statFooter(label: "Sum", value: MathEngine.format(MathEngine.numbers(in: draft, skipFirstLine: true).reduce(0, +)))
        case .avg:
            let nums = MathEngine.numbers(in: draft, skipFirstLine: true)
            let avg = nums.isEmpty ? 0 : nums.reduce(0, +) / Double(nums.count)
            statFooter(label: "Avg", value: nums.isEmpty ? "—" : MathEngine.format(avg))
        default:
            EmptyView()
        }
    }

    private var countFooter: some View {
        let lines = draft.components(separatedBy: "\n").enumerated().filter { $0.offset > 0 }
        let nonEmpty = lines.filter {
            let t = $0.element.trimmingCharacters(in: .whitespaces)
            return !t.isEmpty && !t.hasPrefix("//")
        }
        let items = nonEmpty.count
        let lineCount = lines.count
        let words = nonEmpty
            .flatMap { $0.element.split { !$0.isLetter && !$0.isNumber } }
            .count
        return HStack(spacing: 16) {
            stat("Items", String(items))
            stat("Words", String(words))
            stat("Lines", String(lineCount))
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.background.opacity(0.4))
        .overlay(Divider(), alignment: .top)
    }

    private func statFooter(label: String, value: String) -> some View {
        HStack {
            stat(label, value)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.background.opacity(0.4))
        .overlay(Divider(), alignment: .top)
    }

    private func stat(_ label: String, _ value: String) -> some View {
        HStack(spacing: 6) {
            Text(label.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 12, weight: .medium, design: .monospaced))
        }
    }
}
