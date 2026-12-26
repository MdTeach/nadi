// swift-tools-version:6.0
import PackageDescription

let package = Package(
  name: "NadiSDK",
  platforms: [.macOS(.v14), .iOS(.v17)],
  products: [
    .library(name: "NadiSDK", targets: ["NadiSDK"])
  ],
  targets: [
    .binaryTarget(
      name: "nadiFFI",
      path: "Frameworks/nadi.xcframework"
    ),
    .target(
      name: "NadiSDK",
      dependencies: ["nadiFFI"],
      path: "Sources/"
    ),
    .testTarget(
      name: "NadiSDKTests",
      dependencies: ["NadiSDK"],
      path: "Tests/"
    ),
  ],
  swiftLanguageModes: [.v5]
)
