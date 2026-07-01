import Foundation
import UIKit
import StoreKit

@objc(ExternalPurchaseLink)
class ExternalPurchaseLink: CDVPlugin {
    private let externalPurchaseTokenQueryItemName = "externalPurchaseToken"

    @objc(canOpen:)
    func canOpen(command: CDVInvokedUrlCommand) {
        Task { @MainActor in
            let canOpen = await self.canOpenExternalPurchases()
            let result = CDVPluginResult(status: CDVCommandStatus_OK, messageAs: canOpen)
            self.commandDelegate.send(result, callbackId: command.callbackId)
        }
    }

    @objc(open:)
    func open(command: CDVInvokedUrlCommand) {
        guard let url = validURL(from: command.arguments.first) else {
            let result = CDVPluginResult(status: CDVCommandStatus_ERROR, messageAs: "A valid URL string is required.")
            commandDelegate.send(result, callbackId: command.callbackId)
            return
        }

        Task { @MainActor in
            guard self.canMakePayments() else {
                self.sendError("Payments are not allowed for this Apple ID or device.", callbackId: command.callbackId)
                return
            }

            guard await self.canPresentExternalPurchaseNotice() else {
                self.sendError("External purchases are not available for the current App Store storefront or app entitlements.", callbackId: command.callbackId)
                return
            }

            if #available(iOS 17.4, *) {
                do {
                    let noticeResult = try await ExternalPurchase.presentNoticeSheet()

                    switch noticeResult {
                    case .continuedWithExternalPurchaseToken(let token):
                        let purchaseURL = self.urlByAppendingExternalPurchaseToken(token, to: url)
                        guard UIApplication.shared.canOpenURL(purchaseURL) else {
                            self.sendError("The URL cannot be opened.", callbackId: command.callbackId)
                            return
                        }

                        UIApplication.shared.open(purchaseURL, options: [:]) { completed in
                            let status: CDVCommandStatus = completed ? CDVCommandStatus_OK : CDVCommandStatus_ERROR
                            let message: [String: Any] = [
                                "opened": completed,
                                "externalPurchaseToken": token
                            ]
                            let result = CDVPluginResult(status: status, messageAs: message)
                            self.commandDelegate.send(result, callbackId: command.callbackId)
                        }

                    case .cancelled:
                        self.sendError("The external purchase notice was cancelled.", callbackId: command.callbackId)

                    @unknown default:
                        self.sendError("The external purchase notice returned an unsupported result.", callbackId: command.callbackId)
                    }
                } catch {
                    self.sendError("Unable to present the external purchase notice: \(error.localizedDescription)", callbackId: command.callbackId)
                }
            } else {
                self.sendError("External purchases require iOS 17.4 or later.", callbackId: command.callbackId)
            }
        }
    }

    @MainActor
    private func canOpenExternalPurchases() async -> Bool {
        guard canMakePayments(), await canPresentExternalPurchaseNotice() else {
            return false
        }

        return true
    }

    private func canMakePayments() -> Bool {
        if #available(iOS 15.0, *) {
            return AppStore.canMakePayments
        }

        return SKPaymentQueue.canMakePayments()
    }

    @MainActor
    private func canPresentExternalPurchaseNotice() async -> Bool {
        if #available(iOS 17.4, *) {
            return await ExternalPurchase.canPresent
        }

        return false
    }

    private func urlByAppendingExternalPurchaseToken(_ token: String, to url: URL) -> URL {
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return url
        }

        var queryItems = components.queryItems ?? []
        queryItems.removeAll { $0.name == externalPurchaseTokenQueryItemName }
        queryItems.append(URLQueryItem(name: externalPurchaseTokenQueryItemName, value: token))
        components.queryItems = queryItems

        return components.url ?? url
    }

    private func validURL(from value: Any?) -> URL? {
        guard let urlString = value as? String else {
            return nil
        }

        let trimmedURLString = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedURLString.isEmpty,
              let url = URL(string: trimmedURLString),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              url.host != nil else {
            return nil
        }

        return url
    }

    private func sendError(_ message: String, callbackId: String) {
        let result = CDVPluginResult(status: CDVCommandStatus_ERROR, messageAs: message)
        commandDelegate.send(result, callbackId: callbackId)
    }
}
