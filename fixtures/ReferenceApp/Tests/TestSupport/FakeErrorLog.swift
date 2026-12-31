import Core
import Foundation

/// Collects what the code under test reports to developers.
package final class FakeErrorLog: @unchecked Sendable {
    // `errors` is only touched while holding the lock.
    private let lock = NSLock()
    private var errors: [any Error] = []

    package init() {}

    package var count: Int { lock.withLock { errors.count } }
    package var isEmpty: Bool { lock.withLock { errors.isEmpty } }

    package var report: ErrorReport {
        { [self] error in lock.withLock { errors.append(error) } }
    }
}
