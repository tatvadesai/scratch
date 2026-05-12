import SwiftUI

struct ContentView: View {
    @ObservedObject var store: NoteStore
    @FocusState private var searchFocused: Bool

    var body: some View {
        HSplitView {
            sidebar
                .frame(minWidth: 180, idealWidth: 200, maxWidth: 280)
            detail
                .frame(minWidth: 320)
        }
        .frame(minWidth: 560, minHeight: 360)
        .background(.ultraThinMaterial)
        .background(hiddenShortcuts)
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Search", text: $store.search)
                    .textFieldStyle(.plain)
                    .focused($searchFocused)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(.background.opacity(0.4))

            Divider()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(store.filteredNotes) { note in
                        NoteRow(note: note, selected: note.id == store.currentID)
                            .contentShape(Rectangle())
                            .onTapGesture { store.select(note.id) }
                    }
                }
            }
        }
        .background(.background.opacity(0.2))
    }

    // MARK: - Detail

    @ViewBuilder
    private var detail: some View {
        if let current = store.current {
            NoteDetail(
                note: current,
                onChange: { store.updateCurrent(body: $0) }
            )
            .id(current.id)
        } else {
            Text("No note").foregroundStyle(.secondary)
        }
    }

    // MARK: - Keyboard shortcuts

    private var hiddenShortcuts: some View {
        VStack {
            Button("New") { store.newNote() }
                .keyboardShortcut("n", modifiers: .command)
            Button("Delete") { store.deleteCurrent() }
                .keyboardShortcut("d", modifiers: .command)
            Button("Prev") { store.navigate(-1) }
                .keyboardShortcut("[", modifiers: .command)
            Button("Next") { store.navigate(1) }
                .keyboardShortcut("]", modifiers: .command)
            Button("Find") { searchFocused = true }
                .keyboardShortcut("f", modifiers: .command)
        }
        .opacity(0)
        .frame(width: 0, height: 0)
    }
}

// MARK: - Sidebar row

private struct NoteRow: View {
    let note: Note
    let selected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(note.title)
                .font(.system(size: 13, weight: .medium))
                .lineLimit(1)
            Text(note.updatedAt.formatted(.relative(presentation: .named)))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(selected ? Color.accentColor.opacity(0.25) : Color.clear)
    }
}

// MARK: - Detail (editor + mode footer)

private struct NoteDetail: View {
    let note: Note
    let onChange: (String) -> Void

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

    /// Lines in list mode that should render a checkbox glyph.
    /// Excludes line 0 (keyword), empty lines, comments, and headings.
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

    /// Lines whose text ends with the check trigger `/x` — render as checked.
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
                checkedLines: checkedLines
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
        let nonEmpty = lines.filter { !$0.element.trimmingCharacters(in: .whitespaces).isEmpty && !$0.element.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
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
