import Foundation

public struct Note: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var title: String
    public var body: String
    public var updatedAt: Date

    public init(id: UUID = UUID(), title: String, body: String, updatedAt: Date) {
        self.id = id
        self.title = title
        self.body = body
        self.updatedAt = updatedAt
    }
}

public protocol NoteStoring: Sendable {
    func loadNotes() async throws -> [Note]
    func save(_ notes: [Note]) async throws
}
