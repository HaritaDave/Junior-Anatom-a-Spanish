//
//  StoreKitManager.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 01/12/26.
//



import Foundation
import StoreKit
import Combine

@MainActor
final class StoreKitManager: ObservableObject {

    // MARK: - Published Properties

    @Published private(set) var products: [String: Product] = [:]

    @Published private(set) var purchasedProductIDs: Set<String> = []

    @Published private(set) var isLoadingProducts = false

    @Published private(set) var errorMessage: String?

    // MARK: - Private Properties

    private var transactionUpdatesTask: Task<Void, Never>?

    // MARK: - Initialization

    init() {
        transactionUpdatesTask = Task {
            await observeTransactionUpdates()
        }
    }

    // MARK: - Load Products

    func loadProducts(productIDs: Set<String>) async throws {

        guard !productIDs.isEmpty else {
            products = [:]
            return
        }

        isLoadingProducts = true
        errorMessage = nil

        defer {
            isLoadingProducts = false
        }

        do {
            let storeProducts = try await Product.products(
                for: Array(productIDs)
            )

            products = Dictionary(
                uniqueKeysWithValues: storeProducts.map {
                    ($0.id, $0)
                }
            )

            // Check whether App Store returned every requested product.
            let returnedIDs = Set(products.keys)
            let missingIDs = productIDs.subtracting(returnedIDs)

            if !missingIDs.isEmpty {
                print("StoreKit products not found: \(missingIDs)")
            }

        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }

    // MARK: - Purchase

    func purchase(productID: String) async throws -> PurchaseOutcome {

        guard let product = products[productID] else {
            throw StoreKitManagerError.productNotFound(productID)
        }

        print("🛒 Starting purchase")
        print("Product ID:", productID)
        print("Product:", product.displayName)

        do {
            let result = try await product.purchase()

            switch result {

            case .success(let verification):

                let transaction = try verifiedTransaction(
                    from: verification
                )

                guard transaction.revocationDate == nil else {
                    throw StoreKitManagerError.transactionRevoked
                }

                purchasedProductIDs.insert(transaction.productID)

                await transaction.finish()
                await refreshPurchasedProducts()

                print("✅ Purchase successful:", transaction.productID)

                return .success

            case .userCancelled:

                print("⚠️ Purchase cancelled by StoreKit")
                print("Product ID:", productID)

                return .cancelled

            case .pending:

                print("⏳ Purchase pending approval")
                print("Product ID:", productID)

                return .pending

            @unknown default:

                print("❌ Unknown StoreKit purchase result")
                print("Product ID:", productID)

                return .unknown
            }

        } catch {

            let nsError = error as NSError

            print("❌ STOREKIT PURCHASE ERROR")
            print("Product ID:", productID)
            print("Error Domain:", nsError.domain)
            print("Error Code:", nsError.code)
            print("Description:", nsError.localizedDescription)
            print("Failure Reason:", nsError.localizedFailureReason ?? "N/A")
            print("Recovery Suggestion:", nsError.localizedRecoverySuggestion ?? "N/A")
            print("Underlying Error:", nsError.userInfo[NSUnderlyingErrorKey] ?? "N/A")
            print("Full Details:", nsError.userInfo)

            throw error
        }
    }

    // MARK: - Restore Purchases

    func restorePurchases() async throws {

        errorMessage = nil

        do {
            // Ask the App Store to synchronize purchase history.
            try await AppStore.sync()

            // Read currently verified entitlements.
            await refreshPurchasedProducts()

        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }

    // MARK: - Refresh Purchased Products

    func refreshPurchasedProducts() async {

        var restoredProductIDs = Set<String>()

        for await result in Transaction.currentEntitlements {

            guard case .verified(let transaction) = result else {
                continue
            }

            // Only active, non-revoked entitlements are accepted.
            guard transaction.revocationDate == nil else {
                continue
            }

            restoredProductIDs.insert(transaction.productID)
        }

        purchasedProductIDs = restoredProductIDs
    }

    // MARK: - Transaction Updates

    private func observeTransactionUpdates() async {

        for await result in Transaction.updates {

            do {
                let transaction = try verifiedTransaction(
                    from: result
                )

                if transaction.revocationDate == nil {
                    purchasedProductIDs.insert(transaction.productID)
                } else {
                    purchasedProductIDs.remove(transaction.productID)
                }

                await transaction.finish()

                await refreshPurchasedProducts()

            } catch {
                print("Transaction verification failed: \(error)")
            }
        }
    }

    // MARK: - Transaction Verification

    private func verifiedTransaction(
        from result: VerificationResult<Transaction>
    ) throws -> Transaction {

        switch result {

        case .verified(let transaction):
            return transaction

        case .unverified(_, let error):
            throw StoreKitManagerError.verificationFailed(
                error.localizedDescription
            )
        }
    }

    // MARK: - Purchase Status

    func isPurchased(_ productID: String) -> Bool {
        purchasedProductIDs.contains(productID)
    }
}

// MARK: - Purchase Outcome

enum PurchaseOutcome {
    case success
    case cancelled
    case pending
    case unknown
}

// MARK: - Errors

enum StoreKitManagerError: LocalizedError {

    case productNotFound(String)
    case verificationFailed(String)
    case transactionRevoked

    var errorDescription: String? {

        switch self {

        case .productNotFound(let productID):
            return "Product not found in App Store: \(productID)"

        case .verificationFailed(let message):
            return "Purchase verification failed: \(message)"

        case .transactionRevoked:
            return "This purchase has been revoked."
        }
    }
}
