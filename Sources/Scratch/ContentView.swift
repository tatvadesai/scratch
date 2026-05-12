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
            NoteEditor(
                note: current,
                onChange: { store.updateCurrent(body: $0) },
                onToggleChecklist: { line in
                    store.updateCurrent(body: Checklist.toggle(current.body, line: line))
                }
            )
        } else {
            Text("No note").foregroundStyle(.secondary)
        }
    }

    // MARK: - Keyboard shortcuts
    // Hidden buttons attach .keyboardShortcut so they work whenever the panel is key.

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

// MARK: - Note row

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

// MARK: - Editor

private struct NoteEditor: View {
    let note: Note
    let onChange: (String) -> Void
    let onToggleChecklist: (Int) -> Void

    @State private var draft: String = ""

    private var mathResults: [MathEngine.Result] { MathEngine.evaluate(draft) }
    private var checklistItems: [Checklist.Item] { Checklist.items(in: draft) }

    var body: some View {
        VStack(spacing: 0) {
            TextEditor(text: $draft)
                .font(.system(size: 14, design: .monospaced))
                .scrollContentBackground(.hidden)
                .padding(.horizontal, 12)
                .padding(.top, 16)
                .padding(.bottom, 8)
                .onChange(of: draft) { _, new in onChange(new) }
                .onAppear { draft = note.body }
                .onChange(of: note.id) { _, _ in draft = note.body }
                .onChange(of: note.body) { _, new in
                    // Pick up external mutations (e.g. checklist toggle) without clobbering typing.
                    if new != draft { draft = new }
                }

            if !checklistItems.isEmpty {
                resultsPanel(title: "Tasks") {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(checklistItems, id: \.line) { item in
                            HStack(spacing: 8) {
                                Toggle("", isOn: Binding(
                                    get: { item.checked },
                                    set: { _ in onToggleChecklist(item.line) }
                                ))
                                .labelsHidden()
                                .toggleStyle(.checkbox)
                                Text(item.text)
                                    .strikethrough(item.checked, color: .secondary)
                                    .foregroundStyle(item.checked ? .secondary : .primary)
                            }
                            .font(.system(size: 12, design: .monospaced))
                        }
                    }
                }
            }

            if !mathResults.isEmpty {
                resultsPanel(title: "Math") {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(mathResults, id: \.line) { r in
                            HStack(spacing: 8) {
                                Text(r.expression).foregroundStyle(.secondary)
                                Spacer()
                                Text(r.value).fontWeight(.medium)
                            }
                            .font(.system(size: 12, design: .monospaced))
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func resultsPanel<Content: View>(title: String, @ViewBuilder _ content: () -> Content) -> some View {
        Divider()
        ScrollView {
            VStack(alignment: .leading, spacing: 4) {
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                content()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxHeight: 140)
    }
}
