// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MoPromo",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "MoPromo", targets: ["MoPromo"]),
        .library(name: "MoPromoRemote", targets: ["MoPromoRemote"]),
        .library(name: "MoPromoUI", targets: ["MoPromoUI"]),
        .library(name: "MoPromoExamples", targets: ["MoPromoExamples"])
    ],
    targets: [
        .target(name: "MoPromo"),
        .target(name: "MoPromoRemote", dependencies: ["MoPromo"]),
        .target(name: "MoPromoUI", dependencies: ["MoPromo", "MoPromoRemote"]),
        .target(name: "MoPromoExamples", dependencies: ["MoPromo"], resources: [.process("Resources")]),
        .testTarget(name: "MoPromoTests", dependencies: ["MoPromo", "MoPromoRemote"])
    ],
    swiftLanguageModes: [.v6]
)
