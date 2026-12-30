import Observation
import SwiftUI

struct Transaction: Identifiable, Sendable {
    let id: UUID
    let title: String
    let amount: Decimal
}

@MainActor
@Observable
final class TransactionListViewModel {
    private(set) var transactions: [Transaction] = []

    func loadTransactions() {
        transactions = [Transaction(id: UUID(), title: "Coffee", amount: 3.5)]
    }
}

struct TransactionListView: View {
    // Planted: the view creates its own view model as a plain property, so every
    // parent redraw replaces it with a new, empty one.
    let viewModel = TransactionListViewModel()

    var body: some View {
        List(viewModel.transactions) { transaction in
            Text(transaction.title)
        }
        .onAppear { viewModel.loadTransactions() }
    }
}
