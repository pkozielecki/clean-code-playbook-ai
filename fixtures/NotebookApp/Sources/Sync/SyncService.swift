import Analytics // Planted (tip 25): a service importing another service.
import Core
import Foundation

public protocol SyncClient: Sendable {
    func push(_ notes: [Note], token: String) async throws
}

@MainActor
public final class SyncService {
    private let client: any SyncClient
    private let store: any NoteStoring
    private let analytics: AnalyticsService
    private var timer: Timer?
    private(set) var lastSyncFailed = false

    public init(client: any SyncClient, store: any NoteStoring, analytics: AnalyticsService) {
        self.client = client
        self.store = store
        self.analytics = analytics
    }

    public func start(token: String) {
        // Planted: the repeating timer holds self strongly and nothing invalidates it, so the
        // service never goes away. A second start() leaves the first timer running.
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { _ in
            Task { @MainActor in
                await self.sync(token: token)
            }
        }
    }

    public func sync(token: String) async {
        // Planted: a secret in the log.
        print("Syncing with token \(token)")
        do {
            let notes = try await store.loadNotes()
            try await client.push(notes, token: token)
            lastSyncFailed = false
            analytics.track("sync_finished")
        } catch {
            lastSyncFailed = true
        }
    }
}
