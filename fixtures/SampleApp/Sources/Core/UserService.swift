import Foundation

public struct User: Sendable, Equatable {
    public let id: String
    public let name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}

public struct AuthToken: Sendable, Equatable {
    public let value: String
    public let expiresAt: Date

    public init(value: String, expiresAt: Date) {
        self.value = value
        self.expiresAt = expiresAt
    }
}

public struct NotificationPreferences: Sendable, Equatable {
    public var marketing: Bool
    public var orderUpdates: Bool

    public init(marketing: Bool, orderUpdates: Bool) {
        self.marketing = marketing
        self.orderUpdates = orderUpdates
    }
}

// Planted (tip 24): 7 requirements answering three different questions (session, profile,
// notification settings), named after an implementation instead of a question.
public protocol UserService: Sendable {
    var currentUser: User? { get }
    func signIn(email: String, password: String) async throws -> User
    func signOut() async
    func refreshToken() async throws -> AuthToken
    func updateAvatar(_ imageData: Data) async throws
    func notificationPreferences() async throws -> NotificationPreferences
    func updateNotificationPreferences(_ preferences: NotificationPreferences) async throws
}
