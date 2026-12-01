#if canImport(StoreKit)
import Foundation
import StoreKit
import SharedGameKit

@MainActor
final class StoreKitPurchaseService {
    enum PurchaseOutcome: Equatable {
        case success(productID: String, transactionID: String)
        case cancelled
        case pending
        case failed(String)
    }

    private(set) var products: [Product] = []
    private(set) var statusText: String = "Store wird geladen"

    private var updatesTask: Task<Void, Never>?

    var productIDs: Set<String> {
        Set(StoreProductIDs.coinPackages.map(\.id) + [StoreProductIDs.trashPassMonthly])
    }

    init() {
        updatesTask = listenForTransactions()
    }

    deinit {
        updatesTask?.cancel()
    }

    func loadProducts() async {
        do {
            products = try await Product.products(for: productIDs)
            statusText = products.isEmpty ? "Keine Store-Produkte gefunden" : "Store bereit"
        } catch {
            statusText = "Store konnte nicht geladen werden"
        }
    }

    func displayPrice(for productID: String) -> String {
        products.first(where: { $0.id == productID })?.displayPrice
            ?? StoreProductIDs.coinPackages.first(where: { $0.id == productID })?.fallbackPrice
            ?? "1,99 €"
    }

    func purchase(productID: String) async -> PurchaseOutcome {
        guard let product = products.first(where: { $0.id == productID }) else {
            return .failed("Produkt nicht geladen")
        }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await transaction.finish()
                return .success(productID: transaction.productID, transactionID: String(transaction.id))
            case .userCancelled:
                return .cancelled
            case .pending:
                return .pending
            @unknown default:
                return .failed("Unbekannte StoreKit-Antwort")
            }
        } catch {
            return .failed("Kauf konnte nicht abgeschlossen werden")
        }
    }

    func restorePurchases() async -> [PurchaseOutcome] {
        var restored: [PurchaseOutcome] = []
        for await result in Transaction.currentEntitlements {
            do {
                let transaction = try checkVerified(result)
                restored.append(.success(productID: transaction.productID, transactionID: String(transaction.id)))
            } catch {
                restored.append(.failed("Kauf konnte nicht verifiziert werden"))
            }
        }
        return restored
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task { [weak self] in
            for await result in Transaction.updates {
                guard self != nil else { return }
                if case .verified(let transaction) = result {
                    await transaction.finish()
                }
            }
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreKitError.notEntitled
        case .verified(let safe):
            return safe
        }
    }
}
#endif
