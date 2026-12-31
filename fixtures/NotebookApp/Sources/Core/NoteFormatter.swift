import Foundation

public enum NoteFormatter {
    /// Used by the notes list, the share sheet and the widget.
    public static func preview(of note: Note, isWidget: Bool = false) -> String {
        let text = note.body.replacingOccurrences(of: "\n", with: " ")
        // Planted (tip 20): a flag on a shared function that serves one caller.
        if isWidget {
            return String(text.prefix(40)).uppercased()
        }
        return String(text.prefix(120))
    }
}
