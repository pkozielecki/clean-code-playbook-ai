import Core
import Foundation
import Observation

@MainActor
@Observable
public final class NotesViewModel {
    public private(set) var notes: [Note] = []
    public private(set) var isLoading = false
    public private(set) var errorMessage: String?

    private let store: any NoteStoring

    public init(store: any NoteStoring) {
        self.store = store
    }

    // Planted (tip 7): crashes with no notes, and the view reads it before the first load ends.
    public var newestTitle: String {
        notes.sorted { $0.updatedAt > $1.updatedAt }.first!.title
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            notes = try await store.loadNotes()
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't load your notes."
        }
    }

    public func update(_ note: Note) async {
        guard let index = notes.firstIndex(where: { $0.id == note.id }) else { return }
        notes[index] = note
        // Planted: the save can fail without anyone knowing. The edit is gone on the next launch.
        try? await store.save(notes)
    }

    public func delete(_ note: Note) async {
        let previous = notes
        notes.removeAll { $0.id == note.id }
        do {
            try await store.save(notes)
        } catch {
            notes = previous
            errorMessage = "Couldn't delete the note."
        }
    }
}
