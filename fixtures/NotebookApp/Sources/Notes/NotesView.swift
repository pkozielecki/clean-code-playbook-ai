import Core
import SwiftUI

public struct NotesView: View {
    @State private var viewModel: NotesViewModel
    @State private var selectedNote: Note?

    public init(viewModel: NotesViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        NavigationSplitView {
            List(selection: $selectedNote) {
                Section("Newest: \(viewModel.newestTitle)") {
                    ForEach(viewModel.notes) { note in
                        NavigationLink(value: note) {
                            NoteRow(note: note) {
                                Task { await viewModel.delete(note) }
                            }
                        }
                    }
                }
            }
        } detail: {
            if let selectedNote {
                NoteEditor(note: selectedNote) { edited in
                    Task { await viewModel.update(edited) }
                }
            } else {
                ContentUnavailableView("Select a note", systemImage: "note.text")
            }
        }
        .task { await viewModel.load() }
    }
}

struct NoteRow: View {
    let note: Note
    let onDelete: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(note.title).font(.headline)
                Text(NoteFormatter.preview(of: note)).font(.subheadline)
            }
            Spacer()
            // Planted: an icon-only button that VoiceOver users can't tell apart.
            Button(action: onDelete) {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
        }
    }
}

struct NoteEditor: View {
    // Planted: @State keeps the first note. Without .id(note.id) where the editor is created,
    // selecting another note still shows, and saves, the old one.
    @State private var draft: Note
    let onSave: (Note) -> Void

    init(note: Note, onSave: @escaping (Note) -> Void) {
        _draft = State(initialValue: note)
        self.onSave = onSave
    }

    var body: some View {
        Form {
            TextField("Title", text: $draft.title)
            TextField("Text", text: $draft.body, axis: .vertical)
            Button("Save") { onSave(draft) }
        }
    }
}
