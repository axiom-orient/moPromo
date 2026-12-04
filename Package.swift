// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MoPromo",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "MoPromo", targets: ["MoPromo"]),
        .library(name: "MoPromoRemote", targets: ["MoPromoRemote"]),
        .library(name: "MoPromoUI", targets: ["MoPromoUI"]),
        .library(name: "MoPromoExamples", targets: ["MoPromoExamples"]),
        .library(name: "MoPromoLiveText", targets: ["MoPromoLiveText"])
    ],
    dependencies: [.package(url: "https://github.com/axiom-orient/LiveText.git", revision: "ff4a269047355ec926a06aad7e166ed5f1915659")],
    targets: [
        .target(name: "MoPromo"),
        .target(name: "MoPromoRemote", dependencies: ["MoPromo"]),
        .target(name: "MoPromoUI", dependencies: ["MoPromo", "MoPromoRemote"]),
        .target(name: "MoPromoLiveText", dependencies: ["MoPromo", "MoPromoUI",
            .product(name: "LiveTextApple", package: "LiveText"),
            .product(name: "LiveTextWritingUI", package: "LiveText"),
            .product(name: "DustKit", package: "LiveText"),
            .product(name: "LiveTextPresentation", package: "LiveText")]),
        .target(name: "MoPromoExamples", dependencies: ["MoPromo"], resources: [.process("Resources")]),
        .testTarget(name: "MoPromoTests", dependencies: ["MoPromo", "MoPromoRemote"])
    ],
    swiftLanguageModes: [.v6]
)
