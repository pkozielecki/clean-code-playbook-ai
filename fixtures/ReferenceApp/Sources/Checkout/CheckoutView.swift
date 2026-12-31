import Core
import SwiftUI

struct CheckoutView: View {
    @State private var viewModel: CheckoutViewModel
    private let onFinish: @MainActor (CheckoutResult) -> Void

    init(loader: any BasketLoading, onFinish: @escaping @MainActor (CheckoutResult) -> Void) {
        self.onFinish = onFinish
        _viewModel = State(initialValue: CheckoutViewModel(loader: loader))
    }

    var body: some View {
        ZStack { // Not a Group: its modifiers apply to each branch, so a change of phase could start another load.
            switch viewModel.phase {
            case .loading:
                ProgressView("Loading your basket")
            case let .failed(error):
                BasketFailureView(error: error, onRetry: viewModel.reload)
            case let .loaded(loaded):
                BasketView(basket: loaded.basket, notice: viewModel.notice) {
                    onFinish(.loyaltyRequested(total: loaded.basket.total))
                }
                .refreshable { await viewModel.refresh() }
            }
        }
        .navigationTitle("Basket")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Refresh", systemImage: "arrow.clockwise", action: viewModel.reload)
                    .keyboardShortcut("r")
                    .disabled(viewModel.isLoading)
            }
        }
        .task(id: viewModel.loadRequest) {
            await viewModel.load()
            guard !Task.isCancelled else { return }
            AccessibilityNotification.Announcement(viewModel.announcement).post()
        }
    }
}

#Preview {
    NavigationStack {
        CheckoutView(loader: PreviewLoader(), onFinish: { _ in })
    }
}

private struct PreviewLoader: BasketLoading {
    func loadBasket() async throws -> LoadedBasket {
        let mug = BasketItem(id: "mug", name: "Mug", price: 12.5, quantity: 2)
        return LoadedBasket(basket: Basket(items: [mug], currencyCode: "EUR"), freshness: .current)
    }
}
