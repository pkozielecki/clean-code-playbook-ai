import SwiftUI

struct LoyaltyView: View {
    let points: Int
    let onFinish: @MainActor (LoyaltyResult) -> Void

    var body: some View {
        NavigationStack {
            ScrollView { summary }
                .scrollBounceBehavior(.basedOnSize)
                .navigationTitle("Loyalty points")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { onFinish(.closed) }
                    }
                }
        }
        #if os(macOS)
        .frame(minWidth: 360, minHeight: 260) // A sheet takes its size from its content, and a ScrollView has none.
        #endif
    }

    private var summary: some View {
        VStack(spacing: 12) {
            Image(systemName: "star.circle.fill")
                .font(.largeTitle)
                .imageScale(.large)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            Text(points == 1 ? "1 point" : "\(points) points")
                .font(.largeTitle.bold())
            Text("That's what this basket would earn: 1 point for every full 10 you spend.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .padding()
    }
}

#Preview {
    LoyaltyView(points: 12, onFinish: { _ in })
}
