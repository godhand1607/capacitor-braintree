import Foundation
import Braintree
import PassKit

@objc public class Braintree: NSObject {

    private var braintreeClient: BTAPIClient?
    private var dataCollector: BTDataCollector?
    private var deviceDataCollector: String?
    private var token: String?
    private var threeDSecureClient: BTThreeDSecureClient?

    // Apple Pay configuration
    private var applePayMerchantID: String?
    private var currencyCode: String?
    private var countryCode: String?
    private var supportedNetworks: [PKPaymentNetwork]?

    // 3D Secure
    private var threeDResultNonce: String?

    // Apple Pay completion handler
    private var applePayCompletion: (([String: Any]) -> Void)?

    @objc public func initialize(token: String) -> Bool {
        self.token = token

        guard let token = self.token else {
            return false
        }

        braintreeClient = BTAPIClient(authorization: token)

        guard let braintreeClient = braintreeClient else {
            return false
        }

        dataCollector = BTDataCollector(apiClient: braintreeClient)
        dataCollector?.collectDeviceData { [weak self] deviceData, error in
            self?.deviceDataCollector = deviceData
        }

        return true
    }

    @objc public func canMakePayments() -> Bool {
        return PKPaymentAuthorizationViewController.canMakePayments()
    }

    @objc public func setupApplePay(merchantId: String, currency: String, country: String, cardTypes: [String]) -> Bool {
        guard PKPaymentAuthorizationViewController.canMakePayments() else {
            return false
        }

        applePayMerchantID = merchantId
        currencyCode = currency
        countryCode = country
        supportedNetworks = mapCardTypes(cardTypes)

        return true
    }

    @objc public func launchApplePay(description: String, amount: String, requiredShippingContactFields: [String], viewController: UIViewController, completion: @escaping ([String: Any]) -> Void) {
        guard let braintreeClient = braintreeClient else {
            completion(["error": "Braintree client not initialized"])
            return
        }

        let applePayClient = BTApplePayClient(apiClient: braintreeClient)

        applePayClient.makePaymentRequest { [weak self] paymentRequest, error in
            guard let self = self, let paymentRequest = paymentRequest else {
                completion(["error": error?.localizedDescription ?? "Failed to create payment request"])
                return
            }

            paymentRequest.paymentSummaryItems = [
                PKPaymentSummaryItem(label: description, amount: NSDecimalNumber(string: amount))
            ]
            paymentRequest.merchantIdentifier = self.applePayMerchantID ?? ""
            paymentRequest.currencyCode = self.currencyCode ?? "USD"
            paymentRequest.countryCode = self.countryCode ?? "US"
            paymentRequest.supportedNetworks = self.supportedNetworks ?? [.visa, .masterCard]
            paymentRequest.merchantCapabilities = PKMerchantCapability.threeDSecure
            paymentRequest.requiredShippingContactFields = self.mapContactFields(requiredShippingContactFields)

            // Store the completion handler for later use
            self.applePayCompletion = completion

            // Present the payment sheet using the provided view controller
            let paymentViewController = PKPaymentAuthorizationViewController(paymentRequest: paymentRequest)
            paymentViewController?.delegate = self
            viewController.present(paymentViewController!, animated: true)
        }
    }

    @objc public func verifyCard(amount: String, nonce: String, email: String, billingAddress: [String: String], completion: @escaping ([String: Any]) -> Void) {
        guard let braintreeClient = braintreeClient else {
            completion(["error": "Braintree client not initialized"])
            return
        }

        threeDSecureClient = BTThreeDSecureClient(apiClient: braintreeClient)

        let threeDSecureRequest = BTThreeDSecureRequest()
        threeDSecureRequest.amount = NSDecimalNumber(string: amount)
        threeDSecureRequest.nonce = nonce
        threeDSecureRequest.email = email

        let address = BTThreeDSecurePostalAddress()
        address.givenName = billingAddress["givenName"] ?? ""
        address.surname = billingAddress["surname"] ?? ""
        address.phoneNumber = billingAddress["phoneNumber"] ?? ""
        address.countryCodeAlpha2 = billingAddress["countryCodeAlpha2"] ?? ""
        threeDSecureRequest.billingAddress = address

//        threeDSecureRequest.versionRequested = .version2
        threeDSecureRequest.threeDSecureRequestDelegate = self

        // Reset cached nonce
        threeDResultNonce = nil

        guard let threeDSecureClient = threeDSecureClient else {
            completion(["error": "ThreeDSecure client not initialized"])
            return
        }

        threeDSecureClient.startPaymentFlow(threeDSecureRequest) { [weak self] result, error in
            guard let self = self else {
                completion(["error": "Self reference lost"])
                return
            }

            var response: [String: Any] = [:]

            if let error = error {
                if error as? BTThreeDSecureError == BTThreeDSecureError.canceled {
                    response["nonce"] = self.threeDResultNonce
                    response["deviceData"] = self.deviceDataCollector
                } else {
                    response["error"] = error.localizedDescription
                }
            } else if let threeDSecureResult = result as? BTThreeDSecureResult {
                response["nonce"] = threeDSecureResult.tokenizedCard!.nonce
                response["deviceData"] = self.deviceDataCollector
            }

            completion(response)
        }
    }

    private func mapCardTypes(_ cardTypes: [String]) -> [PKPaymentNetwork] {
        var networks: [PKPaymentNetwork] = []

        for cardType in cardTypes {
            switch cardType.lowercased() {
            case "visa":
                networks.append(.visa)
            case "mastercard":
                networks.append(.masterCard)
            case "amex":
                networks.append(.amex)
            default:
                print("Unsupported card type: \(cardType)")
            }
        }

        return networks
    }

    private func mapContactFields(_ contactFields: [String]) -> Set<PKContactField> {
        var fields: Set<PKContactField> = []

        for field in contactFields {
            switch field {
            case "name":
                fields.insert(.name)
            case "emailAddress":
                fields.insert(.emailAddress)
            case "phoneNumber":
                fields.insert(.phoneNumber)
            default:
                print("Unsupported contact field: \(field)")
            }
        }

        return fields
    }
}

// MARK: - PKPaymentAuthorizationViewControllerDelegate
extension Braintree: PKPaymentAuthorizationViewControllerDelegate {
    public func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didAuthorizePayment payment: PKPayment, handler completion: @escaping (PKPaymentAuthorizationResult) -> Void) {
        guard let braintreeClient = braintreeClient else {
            completion(PKPaymentAuthorizationResult(status: .failure, errors: nil))
            return
        }

        let applePayClient = BTApplePayClient(apiClient: braintreeClient)

        applePayClient.tokenize(payment) { [weak self] tokenizedApplePayPayment, error in
            guard let self = self else { return }

            if let tokenizedApplePayPayment = tokenizedApplePayPayment {
                // Success - return the tokenized result to the Capacitor app
                let contactInfo: [String: Any] = [
                    "userCancelled": false,
                    "firstName": payment.shippingContact?.name?.givenName ?? NSNull(),
                    "lastName": payment.shippingContact?.name?.familyName ?? NSNull(),
                    "emailAddress": payment.shippingContact?.emailAddress ?? NSNull(),
                    "phoneNumber": payment.shippingContact?.phoneNumber?.stringValue ?? NSNull(),
                    "nonce": tokenizedApplePayPayment.nonce,
                    "deviceData": self.deviceDataCollector ?? ""
                ]

                // Call the completion handler with the result
                self.applePayCompletion?(contactInfo)

                // Clear the completion handler
                self.applePayCompletion = nil

                completion(PKPaymentAuthorizationResult(status: .success, errors: nil))
            } else {
                // Handle error
                let errorInfo: [String: Any] = [
                    "error": error?.localizedDescription ?? "Failed to tokenize Apple Pay payment"
                ]

                self.applePayCompletion?(errorInfo)
                self.applePayCompletion = nil

                completion(PKPaymentAuthorizationResult(status: .failure, errors: nil))
            }
        }
    }

    public func paymentAuthorizationViewControllerDidFinish(_ controller: PKPaymentAuthorizationViewController) {
        // If we still have a completion handler, it means the user cancelled
        if let completion = applePayCompletion {
            let cancelInfo: [String: Any] = [
                "userCancelled": true
            ]
            completion(cancelInfo)
            applePayCompletion = nil
        }

        controller.dismiss(animated: true)
    }
}

// MARK: - BTThreeDSecureRequestDelegate
extension Braintree: BTThreeDSecureRequestDelegate {
    public func onLookupComplete(_ request: BTThreeDSecureRequest, lookupResult: BTThreeDSecureResult, next: @escaping () -> Void) {
        threeDResultNonce = lookupResult.tokenizedCard!.nonce
        next()
    }
}
