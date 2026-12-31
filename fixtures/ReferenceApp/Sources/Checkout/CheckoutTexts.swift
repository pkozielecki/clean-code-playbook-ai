import Core
import Foundation

extension BasketLoadError {
    var title: String {
        switch self {
        case .offline: "You're offline"
        case .unavailable: "The shop isn't answering"
        }
    }

    var advice: String {
        switch self {
        case .offline: "Check your connection, then try again."
        case .unavailable: "It's us, not you. Try again in a moment."
        }
    }
}

extension CheckoutViewModel.Notice {
    var text: String {
        switch self {
        case let .offline(savedAt):
            "You're offline. This is your basket from \(Self.format(savedAt))."
        case let .refreshFailed(savedAt?):
            "Couldn't refresh. This is your basket from \(Self.format(savedAt))."
        case .refreshFailed(nil):
            "Couldn't refresh. This basket may be out of date."
        }
    }

    private static func format(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }
}

extension CheckoutViewModel {
    /// What VoiceOver says when a load ends: the screen may have changed far from where the user is.
    var announcement: String {
        switch phase {
        case .loading: "Loading your basket"
        case let .failed(error): "\(error.title). \(error.advice)"
        case .loaded: notice?.text ?? "Basket up to date"
        }
    }
}
