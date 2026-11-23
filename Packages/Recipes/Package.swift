// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Recipes",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "RecipesData", targets: ["RecipesData"]),
    ],
    targets: [
        .target(name: "RecipesData"),
        .testTarget(name: "RecipesDataTests", dependencies: ["RecipesData"]),
    ]
)
