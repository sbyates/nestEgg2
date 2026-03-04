// StoreManager.swift
import StoreKit
import SwiftUI
import Combine

@MainActor
final class StoreManager: ObservableObject {

    // ── Update these product IDs to match App Store Connect ──────────────
    enum ProductID: String, CaseIterable {
        case proMonthly  = "net.sbyates.nestEgg2.pro.monthly"
        case proAnnual   = "net.sbyates.nestEgg2.pro.annual"
        case proLifetime = "net.sbyates.nestEgg2.pro.lifetime"
    }

    @Published private(set) var availableProducts: [Product]     = []
    @Published private(set) var purchasedProductIDs: Set<String> = []
    @Published private(set) var isLoading: Bool                  = false

    var isPro: Bool { !purchasedProductIDs.isEmpty }

    private var transactionListener: Task<Void, Never>?

    init() {
        transactionListener = listenForTransactions()
        Task { await loadProducts() }
    }

    deinit { transactionListener?.cancel() }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let ids = ProductID.allCases.map(\.rawValue)
            availableProducts = try await Product.products(for: ids)
                .sorted { $0.price < $1.price }
        } catch {
            AppUtilities.reportError(error)
        }
    }

    func purchase(_ productID: ProductID) async throws {
        guard let product = availableProducts.first(where: { $0.id == productID.rawValue }) else {
            throw StoreError.productNotFound
        }
        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            await updatePurchasedProducts()
            await transaction.finish()
        case .userCancelled, .pending:
            break
        @unknown default:
            break
        }
    }

    func restorePurchases() async throws {
        try await AppStore.sync()
        await updatePurchasedProducts()
    }

    func refreshPurchasedProducts() async {
        await updatePurchasedProducts()
    }

    private func updatePurchasedProducts() async {
        var purchased = Set<String>()
        for await result in Transaction.currentEntitlements {
            if case .verified(let tx) = result, tx.revocationDate == nil {
                purchased.insert(tx.productID)
            }
        }
        purchasedProductIDs = purchased
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task(priority: .background) {
            for await result in Transaction.updates {
                if case .verified(let tx) = result {
                    await self.updatePurchasedProducts()
                    await tx.finish()
                }
            }
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified: throw StoreError.failedVerification
        case .verified(let v): return v
        }
    }
}

enum StoreError: LocalizedError {
    case productNotFound
    case failedVerification

    var errorDescription: String? {
        switch self {
        case .productNotFound:
            return NSLocalizedString("store.error.productNotFound", comment: "Product not found in App Store")
        case .failedVerification:
            return NSLocalizedString("store.error.failedVerification", comment: "Purchase verification failed")
        }
    }
}
