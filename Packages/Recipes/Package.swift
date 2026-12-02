// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Recipes",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "RecipesDomain", targets: ["RecipesDomain"]),
        .library(name: "RecipesData", targets: ["RecipesData"]),
        .library(name: "RecipesPresentation", targets: ["RecipesPresentation"]),
    ],
    dependencies: [
        .package(path: "../APIClient"),
    ],
    targets: [
        .target(name: "RecipesDomain"),
        .target(name: "RecipesData", dependencies: ["RecipesDomain", "APIClient"]),
        .target(
            name: "RecipesPresentation",
            dependencies: ["RecipesDomain"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(name: "RecipesDomainTests", dependencies: ["RecipesDomain"]),
        .testTarget(name: "RecipesPresentationTests", dependencies: ["RecipesPresentation", "RecipesDomain"]),
        .testTarget(name: "RecipesDataTests", dependencies: ["RecipesData", "RecipesDomain", "APIClient"]),
    ]
)
