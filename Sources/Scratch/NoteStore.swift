import Foundation
import Combine

struct Note: Codable, Identifiable, Equatable {
    let id: UUID
    var body: String
    var createdAt: Date
    var updatedAt: Date

    init(id: UUID = UUID(), body: String = "", createdAt: Date = Date(), updatedAt: Date = Date()) {
        self.id = id
        self.body = body
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// First non-empty line, trimmed, used as a display title.
    var title: String {
        for line in body.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if !trimmed.isEmpty { return trimmed }
        }
        return "New note"
    }
}

final class NoteStore: ObservableObject {
    @Published var notes: [Note] = []
    @Published var currentID: UUID?
    @Published var search: String = ""

    private let url: URL
    private var saveTask: DispatchWorkItem?

    init() {
        let fm = FileManager.default
        let base = try! fm.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent("Scratch", isDirectory: true)
        try? fm.createDirectory(at: base, withIntermediateDirectories: true)
        self.url = base.appendingPathComponent("notes.json")

        load()
        // Sweep empties from prior sessions — fresh launches start clean.
        notes.removeAll { $0.body.trimmingCharacters(in: .whitespaces).isEmpty }
        if notes.isEmpty {
            notes = [Note()]
        }
        currentID = notes.first?.id
    }

    // MARK: - Selection

    var current: Note? {
        guard let id = currentID else { return nil }
        return notes.first { $0.id == id }
    }

    var filteredNotes: [Note] {
        let sorted = notes.sorted { $0.updatedAt > $1.updatedAt }
        let q = search.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return sorted }
        return sorted.filter { $0.body.lowercased().contains(q) }
    }

    /// True iff the current note's body is whitespace-only.
    var currentIsEmpty: Bool {
        guard let cur = current else { return false }
        return cur.body.trimmingCharacters(in: .whitespaces).isEmpty
    }

    func select(_ id: UUID) {
        guard id != currentID else { return }
        discardCurrentIfEmpty()
        currentID = id
    }

    func newNote() {
        // Already on a fresh empty note at the front — keep it.
        if currentIsEmpty, currentPosition == 0 { return }
        discardCurrentIfEmpty()
        let n = Note()
        notes.insert(n, at: 0)
        currentID = n.id
        scheduleSave()
    }

    func deleteCurrent() {
        guard let id = currentID, let idx = notes.firstIndex(where: { $0.id == id }) else { return }
        notes.remove(at: idx)
        if notes.isEmpty {
            newNote()
        } else {
            currentID = notes[min(idx, notes.count - 1)].id
        }
        scheduleSave()
    }

    /// Position of the current note within filteredNotes (0 = newest).
    var currentPosition: Int {
        filteredNotes.firstIndex(where: { $0.id == currentID }) ?? 0
    }

    /// Move to the next-older note. No-op if already at the oldest.
    func goOlder() {
        let list = filteredNotes
        guard let idx = list.firstIndex(where: { $0.id == currentID }) else { return }
        guard idx + 1 < list.count else { return }
        let nextID = list[idx + 1].id
        discardCurrentIfEmpty()
        currentID = nextID
    }

    /// Move to the next-newer note. At the front, create a new empty note.
    func goNewer() {
        let list = filteredNotes
        let idx = list.firstIndex(where: { $0.id == currentID }) ?? 0
        if idx == 0 {
            // Already on the newest — only create a new note if this one isn't empty.
            if let cur = current,
               cur.body.trimmingCharacters(in: .whitespaces).isEmpty {
                return
            }
            newNote()
            return
        }
        let nextID = list[idx - 1].id
        discardCurrentIfEmpty()
        currentID = nextID
    }

    /// Jump to the most-recent note.
    func jumpToNewest() {
        guard let first = filteredNotes.first else { return }
        guard first.id != currentID else { return }
        discardCurrentIfEmpty()
        currentID = first.id
    }

    /// Mark the current note as just-updated (promotes to front).
    func promoteCurrent() {
        guard let id = currentID, let idx = notes.firstIndex(where: { $0.id == id }) else { return }
        notes[idx].updatedAt = Date()
        scheduleSave()
        objectWillChange.send()
    }

    /// Remove the current note if its body is empty. Caller is responsible for
    /// assigning a new currentID afterwards (or for adding a replacement note).
    private func discardCurrentIfEmpty() {
        guard let id = currentID,
              let idx = notes.firstIndex(where: { $0.id == id }),
              notes[idx].body.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        notes.remove(at: idx)
        scheduleSave()
    }

    // MARK: - Mutation

    func updateCurrent(body: String) {
        guard let id = currentID, let idx = notes.firstIndex(where: { $0.id == id }) else { return }
        if notes[idx].body != body {
            notes[idx].body = body
            notes[idx].updatedAt = Date()
            scheduleSave()
            objectWillChange.send()
        }
    }

    // MARK: - Persistence

    private func load() {
        guard let data = try? Data(contentsOf: url),
              let loaded = try? JSONDecoder().decode([Note].self, from: data) else { return }
        notes = loaded
    }

    private func scheduleSave() {
        saveTask?.cancel()
        let task = DispatchWorkItem { [weak self] in self?.save() }
        saveTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: task)
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(notes) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
