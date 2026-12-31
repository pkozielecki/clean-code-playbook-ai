import Core
import SwiftUI

struct BasketFailureView: View {
    let error: BasketLoadError
    let onRetry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label(error.title, systemImage: "exclamationmark.triangle")
        } description: {
            Text(error.advice)
        } actions: {
            Button("Try again", action: onRetry)
        }
    }
}

#Preview {
    BasketFailureView(error: .offline, onRetry: {})
}
