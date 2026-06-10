import SwiftUI
import StoreKit

struct TipJarView: View {
    @Environment(\.dismiss) var dismiss
    @State private var store = TipStore.shared

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text("🎸")
                        .font(.system(size: 56))
                    Text("Support TunerGed")
                        .font(.title2.bold())
                    Text("TunerGed is free. If it helps your playing, a tip keeps the app alive.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding(.top, 24)

                if store.purchaseState == .thanked {
                    VStack(spacing: 8) {
                        Text("Thank you!")
                            .font(.title2.bold())
                        Text("Your support means a lot.")
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                } else if store.products.isEmpty {
                    ProgressView()
                        .padding()
                } else {
                    VStack(spacing: 12) {
                        ForEach(store.products, id: \.id) { product in
                            Button {
                                Task { await store.purchase(product) }
                            } label: {
                                HStack {
                                    Text(product.displayName)
                                        .fontWeight(.semibold)
                                    Spacer()
                                    Text(product.displayPrice)
                                        .foregroundStyle(.secondary)
                                }
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(.thinMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                            .disabled(store.purchaseState == .purchasing)
                        }
                    }
                    .padding(.horizontal)

                    if store.purchaseState == .failed {
                        Text("Purchase failed. Please try again.")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                Spacer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
