import Foundation

@objc public class Braintree: NSObject {
    @objc public func echo(_ value: String) -> String {
        print(value)
        return value
    }
}
