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
        if notes.isEmpty {
            let first = Note()
            notes = [first]
            currentID = first.id
        } else {
            currentID = notes.first?.id
        }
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

    func select(_ id: UUID) {
        currentID = id
    }

    func newNote() {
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

    func navigate(_ direction: Int) {
        let list = filteredNotes
        guard !list.isEmpty else { return }
        let idx = list.firstIndex(where: { $0.id == currentID }) ?? 0
        let next = (idx + direction + list.count) % list.count
        currentID = list[next].id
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
