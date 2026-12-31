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

    func loadTransactions() async {
        transactions = [Transaction(id: UUID(), title: "Coffee", amount: 3.5)]
    }
}

struct TransactionListView: View {
    // Planted (tip 28): the view creates its own view model as a plain property, so every
    // parent redraw replaces it with a new, empty one.
    let viewModel = TransactionListViewModel()

    var body: some View {
        List(viewModel.transactions) { transaction in
            Text(transaction.title)
        }
        // Planted: nothing cancels this Task when the view goes away. .task would.
        .onAppear { Task { await viewModel.loadTransactions() } }
    }
}
