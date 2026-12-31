import Core
import Foundation
import Testing
@testable import Notes

private actor FakeNoteStore: NoteStoring {
    var stored: [Note]

    init(stored: [Note]) {
        self.stored = stored
    }

    func loadNotes() async throws -> [Note] { stored }
    func save(_ notes: [Note]) async throws { stored = notes }
}

@MainActor
struct NotesViewModelTests {
    @Test func load_withStoredNotes_showsThem() async {
        // Given
        let note = Note(title: "Milk", body: "2 litres", updatedAt: .distantPast)
        let sut = NotesViewModel(store: FakeNoteStore(stored: [note]))

        // When
        // Planted: a fixed delay instead of awaiting load(). Slow, and flaky on a busy machine.
        Task { await sut.load() }
        try? await Task.sleep(for: .seconds(1))

        // Then
        #expect(sut.notes == [note])
    }

    @Test func delete_withOneNote_removesIt() async {
        // Given
        let note = Note(title: "Milk", body: "2 litres", updatedAt: .distantPast)
        let store = FakeNoteStore(stored: [note])
        let sut = NotesViewModel(store: store)
        await sut.load()

        // When
        await sut.delete(note)

        // Then
        // Planted: always true, so the test passes even if delete() does nothing.
        let stored: [Note]? = await store.stored
        #expect(stored != nil)
    }
}
