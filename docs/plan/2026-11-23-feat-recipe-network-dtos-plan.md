---
title: "feat: add recipe network DTOs"
type: feat
date: 2026-11-23
---

## feat: add recipe network DTOs - Minimal

Add two `Decodable, Sendable` types that mirror the DummyJSON `GET /recipes` response:
`RecipesPageDTO` (the page wrapper) and `RecipeDTO` (one recipe). They keep the API's own key
names, declare only the fields the app uses, and stay `internal` to the `RecipesData` target of
a new local package, `Packages/Recipes`. This plan creates that package with `RecipesData` and
its tests only; a later mapping step converts the DTOs to domain models.

## Success Criteria

```success-criteria
GOAL: RecipesPageDTO and RecipeDTO, internal to the RecipesData target of a new Packages/Recipes package, decode the DummyJSON /recipes response with a plain JSONDecoder, skip undeclared keys, and fail with the exact DecodingError case when a required key is missing or mistyped.

SUCCESS CRITERIA:
- The package uses the tools version and platforms from AGENTS.md | verify: grep -q '^// swift-tools-version: 6.2' Packages/Recipes/Package.swift && grep -qF '.iOS(.v17), .macOS(.v14)' Packages/Recipes/Package.swift
- Both DTOs live in RecipesData, declare Decodable and Sendable, and carry no access or isolation modifier | verify: grep -q '^struct RecipeDTO: Decodable, Sendable' Packages/Recipes/Sources/RecipesData/DTOs/RecipeDTO.swift && grep -q '^struct RecipesPageDTO: Decodable, Sendable' Packages/Recipes/Sources/RecipesData/DTOs/RecipesPageDTO.swift
- Property names match the API keys, so the DTOs need no CodingKeys | verify: ! grep -rq 'CodingKeys' Packages/Recipes/Sources/RecipesData
- Each DTO has its own test file | verify: test -f Packages/Recipes/Tests/RecipesDataTests/RecipeDTOTests.swift && test -f Packages/Recipes/Tests/RecipesDataTests/RecipesPageDTOTests.swift
- Failure tests match the exact DecodingError case | verify: grep -q 'case let .keyNotFound' Packages/Recipes/Tests/RecipesDataTests/RecipeDTOTests.swift && grep -q 'case let .typeMismatch' Packages/Recipes/Tests/RecipesDataTests/RecipeDTOTests.swift && grep -q 'case let .keyNotFound' Packages/Recipes/Tests/RecipesDataTests/RecipesPageDTOTests.swift
- The app target and Xcode project stay untouched | verify: test ! -d Cookbook_ios/Data && ! grep -q 'Packages/Recipes' Cookbook_ios.xcodeproj/project.xcproj
- SwiftPM output stays out of git | verify: grep -qx '.build/' .gitignore && grep -qx '.swiftpm/' .gitignore
- Package tests pass on the Mac | verify: swift test --package-path Packages/Recipes

NON-GOALS:
- Pagination: RecipesPageDTO declares only `recipes`; the plan that adds paging adds `total`, `skip`, and `limit`.
- RecipesDomain, RecipesPresentation, and the APIClient package; the plans that fill them add them.
- Adding Packages/Recipes to the Xcode project or linking RecipesData into the app; the first plan that injects a repository does that.
- Updating the "Current state and migration" note in AGENTS.md; a separate docs change does that.
- Networking: no API client, URLSession call, or repository.
- Domain models and DTO-to-domain mapping.
- Converting difficulty to an enum or image to a URL; the mapper owns that.
- Tolerating partial data: no optional fields, no lossy array decoding.
- Equatable, Encodable, or any declared conformance beyond Decodable and Sendable.

VERIFICATION COMMAND: grep -q '^// swift-tools-version: 6.2' Packages/Recipes/Package.swift && grep -q '^struct RecipeDTO: Decodable, Sendable' Packages/Recipes/Sources/RecipesData/DTOs/RecipeDTO.swift && grep -q '^struct RecipesPageDTO: Decodable, Sendable' Packages/Recipes/Sources/RecipesData/DTOs/RecipesPageDTO.swift && ! grep -rq 'CodingKeys' Packages/Recipes/Sources/RecipesData && grep -q 'case let .typeMismatch' Packages/Recipes/Tests/RecipesDataTests/RecipeDTOTests.swift && grep -q 'case let .keyNotFound' Packages/Recipes/Tests/RecipesDataTests/RecipesPageDTOTests.swift && test ! -d Cookbook_ios/Data && ! grep -q 'Packages/Recipes' Cookbook_ios.xcodeproj/project.xcproj && grep -qx '.build/' .gitignore && grep -qx '.swiftpm/' .gitignore && swift test --package-path Packages/Recipes
```

## Context

### Decisions made during planning

| Decision | Choice | Why |
|----------|--------|-----|
| API | DummyJSON `GET /recipes` | The user supplied the sample response (below). |
| Location | `Packages/Recipes/Sources/RecipesData/DTOs/` | AGENTS.md sends new data code straight into the feature package. No `Cookbook_ios/Data` folder exists, so nothing needs migrating. |
| Package scope | `RecipesData` and `RecipesDataTests` only | SwiftPM rejects targets with no sources, and `../APIClient` does not exist yet. Domain, Presentation, and APIClient arrive with the plans that fill them. |
| `RecipeDTO` fields | `id`, `name`, `image`, `prepTimeMinutes`, `cookTimeMinutes`, `servings`, `difficulty`, `cuisine`, `rating`, `ingredients`, `instructions` | Covers the list and detail screens. |
| `RecipesPageDTO` fields | `recipes` | AGENTS.md: declare only the fields the app uses. Paging adds `total`, `skip`, and `limit` when it needs them. |
| Optionality | Every field required | A broken API contract throws `DecodingError` at the boundary, not deep in the UI. |
| `difficulty`, `image` | Stay `String` | The DTO mirrors the wire format; an enum or `URL` belongs in the mapper. |
| Conformances | `Decodable, Sendable`, declared explicitly | AGENTS.md: declare `Sendable` where the type is defined, so the compiler checks the contract. |
| Unknown keys | Covered by the sample alone | The sample carries five undeclared keys, scalars and arrays both; an extra fixture would test Foundation, not project code. |
| Failure tests | Missing `name` (`.keyNotFound`), `rating` as a string (`.typeMismatch`), missing `recipes` (`.keyNotFound`) | They record the strict policy at both levels and match the exact case, as AGENTS.md requires. |
| Verification | `swift test` only | The plan leaves the app target and Xcode project untouched, so the simulator suite has nothing new to check. |

### Project facts that shape the code

- **No isolation annotation.** Only `RecipesPresentation` defaults to `MainActor` (AGENTS.md);
  `RecipesData` stays nonisolated, so the DTOs decode off the main actor with no `nonisolated`
  keyword.
- **Plain decoder.** The API already uses camelCase keys. Use `JSONDecoder()` with no key strategy
  and no `CodingKeys`.
- **Access level.** The DTOs stay `internal`; `RecipesDataTests` reaches them with
  `@testable import RecipesData`. The target boundary keeps every other target out.
- **Tests.** Swift Testing (`import Testing`). `swift test --package-path Packages/Recipes` runs
  them on the Mac in seconds, thanks to the `.macOS(.v14)` platform.
- **Git hygiene.** `.gitignore` covers `build/` but not SwiftPM's `.build/` or `.swiftpm/`.

### Sample response (user-provided)

```json
{
  "recipes": [
    {
      "id": 1,
      "name": "Classic Margherita Pizza",
      "ingredients": ["Pizza dough", "Tomato sauce", "Fresh mozzarella cheese"],
      "instructions": [
        "Preheat the oven to 475°F (245°C).",
        "Roll out the pizza dough and spread tomato sauce evenly."
      ],
      "prepTimeMinutes": 20,
      "cookTimeMinutes": 15,
      "servings": 4,
      "difficulty": "Easy",
      "cuisine": "Italian",
      "caloriesPerServing": 300,
      "tags": ["Pizza", "Italian"],
      "userId": 45,
      "image": "https://cdn.dummyjson.com/recipe-images/1.webp",
      "rating": 4.6,
      "reviewCount": 3,
      "mealType": ["Dinner"]
    }
  ],
  "total": 50,
  "skip": 0,
  "limit": 20
}
```

The sample carries undeclared keys at both levels: `caloriesPerServing`, `tags`, `userId`,
`reviewCount`, and `mealType` in the recipe; `total`, `skip`, and `limit` in the page. Decoding
it verbatim proves the DTOs skip keys they do not declare.

### Data model

```mermaid
erDiagram
    RecipesPageDTO ||--o{ RecipeDTO : recipes
    RecipeDTO {
        Int id
        String name
        String image
        Int prepTimeMinutes
        Int cookTimeMinutes
        Int servings
        String difficulty
        String cuisine
        Double rating
        StringArray ingredients
        StringArray instructions
    }
```

## MVP

### Tasks

Each task is one Conventional Commit and ends with `swift test --package-path Packages/Recipes`.

- [ ] `feat: add RecipeDTO in Recipes package`
  - Create `Packages/Recipes/Package.swift` (shape below)
  - Add `.build/` and `.swiftpm/` to `.gitignore`
  - Create `Packages/Recipes/Sources/RecipesData/DTOs/RecipeDTO.swift`
  - Create `Packages/Recipes/Tests/RecipesDataTests/RecipeDTOTests.swift`
- [ ] `feat: add RecipesPageDTO`
  - Create `Packages/Recipes/Sources/RecipesData/DTOs/RecipesPageDTO.swift`
  - Create `Packages/Recipes/Tests/RecipesDataTests/RecipesPageDTOTests.swift`

### Shape of the package

`Packages/Recipes/Package.swift`:

```swift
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
```

### Shape of the types

```swift
// Packages/Recipes/Sources/RecipesData/DTOs/RecipeDTO.swift
struct RecipeDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let image: String
    let prepTimeMinutes: Int
    let cookTimeMinutes: Int
    let servings: Int
    let difficulty: String
    let cuisine: String
    let rating: Double
    let ingredients: [String]
    let instructions: [String]
}
```

```swift
// Packages/Recipes/Sources/RecipesData/DTOs/RecipesPageDTO.swift
struct RecipesPageDTO: Decodable, Sendable {
    let recipes: [RecipeDTO]
}
```

### Shape of the tests

Both files `import Foundation`, `import Testing`, and `@testable import RecipesData`, and hold
their fixtures in a `private enum Fixture` as `static let` raw string literals (`#"""…"""#`), so
`°F` and the quotes need no escaping. No test is parameterized.

**`RecipeDTOTests`** (`@Suite struct RecipeDTOTests`), decoding `RecipeDTO` directly:

- Fixtures: `recipe` (the sample's single recipe object, verbatim), `missingName`, and
  `ratingAsString` (`"rating": "high"`).
- One `@Test` decodes `recipe` and checks all eleven fields, including the exact strings
  `"Preheat the oven to 475°F (245°C)."` and `"https://cdn.dummyjson.com/recipe-images/1.webp"`,
  and `rating == 4.6`.
- Failure tests capture the error and match the case:

  ```swift
  @Test func decodingFailsWhenNameIsMissing() {
      let error = #expect(throws: DecodingError.self) {
          try JSONDecoder().decode(RecipeDTO.self, from: Data(Fixture.missingName.utf8))
      }
      guard case let .keyNotFound(key, _)? = error else {
          Issue.record("Expected keyNotFound, got \(String(describing: error))")
          return
      }
      #expect(key.stringValue == "name")
  }

  @Test func decodingFailsWhenRatingIsAString() {
      let error = #expect(throws: DecodingError.self) {
          try JSONDecoder().decode(RecipeDTO.self, from: Data(Fixture.ratingAsString.utf8))
      }
      guard case let .typeMismatch(type, context)? = error else {
          Issue.record("Expected typeMismatch, got \(String(describing: error))")
          return
      }
      #expect(type == Double.self)
      #expect(context.codingPath.map(\.stringValue) == ["rating"])
  }
  ```

**`RecipesPageDTOTests`** (`@Suite struct RecipesPageDTOTests`), decoding `RecipesPageDTO`:

- Fixtures: `page` (the sample response, verbatim) and `missingRecipes` (`{ "total": 0 }`).
- One `@Test` decodes `page` and checks `recipes.count == 1` and `recipes.first?.id == 1`.
  Recipe fields belong to `RecipeDTOTests`.
- A failure test for `missingRecipes` matches `.keyNotFound` with `key.stringValue == "recipes"`.

## References

- Architecture and conventions: `AGENTS.md` (layer rules, package manifest, testing rules)
- DummyJSON recipes docs: https://dummyjson.com/docs/recipes
