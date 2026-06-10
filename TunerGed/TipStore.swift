import StoreKit
import SwiftUI

@Observable
final class TipStore {
    static let shared = TipStore()

    private let productIDs = [
        "com.uplearned.TunerGed.tip_small",
        "com.uplearned.TunerGed.tip_medium",
        "com.uplearned.TunerGed.tip_large"
    ]

    var products: [Product] = []
    var purchaseState: PurchaseState = .idle

    enum PurchaseState {
        case idle, purchasing, thanked, failed
    }

    init() {
        Task { await loadProducts() }
    }

    func loadProducts() async {
        do {
            products = try await Product.products(for: productIDs)
                .sorted { $0.price < $1.price }
        } catch {
            products = []
        }
    }

    func purchase(_ product: Product) async {
        purchaseState = .purchasing
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                }
                purchaseState = .thanked
            case .userCancelled:
                purchaseState = .idle
            default:
                purchaseState = .failed
            }
        } catch {
            purchaseState = .failed
        }
    }
}
