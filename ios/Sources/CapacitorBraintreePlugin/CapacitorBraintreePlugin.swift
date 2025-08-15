import Foundation
import Capacitor

/**
 * Please read the Capacitor iOS Plugin Development Guide
 * here: https://capacitorjs.com/docs/plugins/ios
 */
@objc(BraintreePlugin)
public class BraintreePlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "BraintreePlugin"
    public let jsName = "Braintree"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "initialize", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "canMakePayments", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "setupApplePay", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "launchApplePay", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "launchGooglePay", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "verifyCard", returnType: CAPPluginReturnPromise)
    ]
    private let implementation = Braintree()

    @objc func initialize(_ call: CAPPluginCall) {
        guard let token = call.getString("token") else {
            call.reject("Token is required")
            return
        }

        let success = implementation.initialize(token: token)
        if success {
            call.resolve()
        } else {
            call.reject("Failed to initialize Braintree")
        }
    }

    @objc func canMakePayments(_ call: CAPPluginCall) {
        let requireExistingPaymentMethods = call.getBool("requireExistingPaymentMethods") ?? false
        let canMakePayments = implementation.canMakePayments()
        call.resolve(["value": canMakePayments])
    }

    @objc func setupApplePay(_ call: CAPPluginCall) {
        guard let merchantId = call.getString("merchantId") else {
            call.reject("Merchant ID is required")
            return
        }

        guard let currency = call.getString("currency") else {
            call.reject("Currency is required")
            return
        }

        guard let country = call.getString("country") else {
            call.reject("Country is required")
            return
        }

        guard let cardTypes = call.getArray("cardTypes") as? [String] else {
            call.reject("Card types are required")
            return
        }

        let success = implementation.setupApplePay(merchantId: merchantId, currency: currency, country: country, cardTypes: cardTypes)
        if success {
            call.resolve()
        } else {
            call.reject("Failed to setup Apple Pay")
        }
    }

    @objc func launchApplePay(_ call: CAPPluginCall) {
        guard let amount = call.getString("amount") else {
            call.reject("Amount is required")
            return
        }

        let primaryDescription = call.getString("primaryDescription") ?? "Payment"
        let requiredShippingContactFields = call.getArray("requiredShippingContactFields") as? [String] ?? []

        // Get the bridge's view controller for presenting the payment sheet
        guard let viewController = self.bridge?.viewController else {
            call.reject("Unable to access view controller")
            return
        }

        implementation.launchApplePay(description: primaryDescription, amount: amount, requiredShippingContactFields: requiredShippingContactFields, viewController: viewController) { result in
            if let error = result["error"] as? String {
                call.reject(error)
            } else {
                call.resolve(result)
            }
        }
    }

    @objc func launchGooglePay(_ call: CAPPluginCall) {
        // Google Pay is Android only, so we'll reject on iOS
        call.unimplemented("Google Pay is not supported on iOS")
    }

    @objc func verifyCard(_ call: CAPPluginCall) {
        guard let amount = call.getString("amount") else {
            call.reject("Amount is required")
            return
        }

        guard let nonce = call.getString("nonce") else {
            call.reject("Nonce is required")
            return
        }

        guard let email = call.getString("email") else {
            call.reject("Email is required")
            return
        }

        guard let billingAddress = call.getObject("billingAddress") as? [String: String] else {
            call.reject("Billing address is required")
            return
        }

        implementation.verifyCard(amount: amount, nonce: nonce, email: email, billingAddress: billingAddress) { result in
            if let error = result["error"] as? String {
                call.reject(error)
            } else {
                call.resolve(result)
            }
        }
    }
}
