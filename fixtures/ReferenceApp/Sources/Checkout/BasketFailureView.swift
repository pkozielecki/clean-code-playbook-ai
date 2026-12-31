import Core
import SwiftUI

struct BasketFailureView: View {
    let error: BasketLoadError
    let onRetry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label(error.title, systemImage: symbol)
        } description: {
            Text(error.advice)
        } actions: {
            Button("Try again", action: onRetry)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
    }

    private var symbol: String {
        switch error {
        case .offline: "wifi.slash"
        case .unavailable: "exclamationmark.triangle"
        }
    }
}

#Preview("Offline") {
    BasketFailureView(error: .offline, onRetry: {})
}

#Preview("Server failure") {
    BasketFailureView(error: .unavailable, onRetry: {})
}
