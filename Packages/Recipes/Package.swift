// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Recipes",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "RecipesDomain", targets: ["RecipesDomain"]),
        .library(name: "RecipesData", targets: ["RecipesData"]),
    ],
    dependencies: [
        .package(path: "../APIClient"),
    ],
    targets: [
        .target(name: "RecipesDomain"),
        .target(name: "RecipesData", dependencies: ["RecipesDomain", "APIClient"]),
        .testTarget(name: "RecipesDomainTests", dependencies: ["RecipesDomain"]),
        .testTarget(name: "RecipesDataTests", dependencies: ["RecipesData", "RecipesDomain", "APIClient"]),
    ]
)
