import Combine
import Foundation
import StoreKit

@MainActor
final class StoreManager: ObservableObject {
    static let monthlyProductID = "com.cindy.EchoTape.pro.monthly"
    static let lifetimeProductID = "com.cindy.EchoTape.pro.lifetime"

    @Published var products: [Product] = []
    @Published var isProUnlocked: Bool = false
    @Published var isLoading: Bool = false
    @Published var statusMessage: LocalizedText? = nil

    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = listenForTransactions()
        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let fetched = try await Product.products(for: [
                Self.monthlyProductID,
                Self.lifetimeProductID
            ])
            products = fetched.sorted { $0.price < $1.price }
        } catch {
            products = []
        }
    }

    func refreshEntitlements() async {
        var unlocked = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result {
                if transaction.productID == Self.monthlyProductID || transaction.productID == Self.lifetimeProductID {
                    unlocked = true
                }
            }
        }
        isProUnlocked = unlocked
    }

    func purchase(_ product: Product) async {
        isLoading = true
        statusMessage = nil
        defer { isLoading = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    await refreshEntitlements()
                    SoundHapticsManager.shared.notifySuccess()
                    statusMessage = LocalizedText(
                        en: "Welcome to EchoTape Pro! All film stocks & studio perks are unlocked.",
                        zh: "欢迎加入 EchoTape Pro！全部胶片画框与工作室权益已解锁。"
                    )
                } else {
                    statusMessage = LocalizedText(
                        en: "Purchase could not be verified.",
                        zh: "购买凭证未能通过校验。"
                    )
                }
            case .userCancelled:
                break
            case .pending:
                statusMessage = LocalizedText(
                    en: "Purchase is pending approval.",
                    zh: "购买正在等待确认。"
                )
            @unknown default:
                break
            }
        } catch {
            statusMessage = LocalizedText(
                en: "StoreKit purchase unavailable right now. Please try again later.",
                zh: "当前暂无法完成 App Store 购买，请稍后重试。"
            )
        }
    }

    func restorePurchases() async {
        isLoading = true
        statusMessage = nil
        defer { isLoading = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            statusMessage = isProUnlocked
                ? LocalizedText(en: "Pro membership restored.", zh: "已恢复 EchoTape Pro 权益。")
                : LocalizedText(en: "No previous Pro purchases found for this Apple ID.", zh: "当前 Apple ID 下暂无历史购买记录。")
        } catch {
            statusMessage = LocalizedText(
                en: "Could not reach App Store to restore right now.",
                zh: "暂时无法连接 App Store 恢复购买。"
            )
        }
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await self?.refreshEntitlements()
                }
            }
        }
    }
}
