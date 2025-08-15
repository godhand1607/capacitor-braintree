// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CapacitorBraintree",
    platforms: [.iOS(.v14)],
    products: [
        .library(
            name: "CapacitorBraintree",
            targets: ["CapacitorBraintreePlugin"])
    ],
    dependencies: [
        .package(url: "https://github.com/ionic-team/capacitor-swift-pm.git", from: "7.0.0"),
        .package(url: "https://github.com/braintree/braintree_ios.git", from: "6.0.0")
    ],
    targets: [
        .target(
            name: "CapacitorBraintreePlugin",
            dependencies: [
                .product(name: "Capacitor", package: "capacitor-swift-pm"),
                .product(name: "Cordova", package: "capacitor-swift-pm"),
                .product(name: "Braintree", package: "braintree_ios")
            ],
            path: "ios/Sources/CapacitorBraintreePlugin"),
        .testTarget(
            name: "CapacitorBraintreePluginTests",
            dependencies: ["CapacitorBraintreePlugin"],
            path: "ios/Tests/BraintreePluginTests")
    ]
)
