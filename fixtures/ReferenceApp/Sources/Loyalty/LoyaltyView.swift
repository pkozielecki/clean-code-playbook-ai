import SwiftUI

struct LoyaltyView: View {
    let points: Int
    let onFinish: @MainActor (LoyaltyResult) -> Void

    var body: some View {
        NavigationStack {
            ViewThatFits(in: .vertical) {
                summary
                ScrollView { summary } // Large text: scroll instead of cutting it off.
            }
            .navigationTitle("Loyalty points")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { onFinish(.closed) }
                }
            }
        }
    }

    private var summary: some View {
        VStack(spacing: 8) {
            Text(points == 1 ? "1 point" : "\(points) points")
                .font(.title)
            Text("That's what this basket would earn: 1 point for every full 10 you spend.")
        }
        .accessibilityElement(children: .combine)
        .padding()
    }
}

#Preview {
    LoyaltyView(points: 12, onFinish: { _ in })
}
