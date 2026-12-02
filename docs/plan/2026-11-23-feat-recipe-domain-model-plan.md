---
title: "feat: add recipe domain model"
type: feat
date: 2026-11-23
---

## feat: add recipe domain model - Standard

## Overview

Codelab practice task 2.2, "Domain model". Add a `RecipesDomain` target to `Packages/Recipes`
with the types the rest of the app uses: `Recipe`, `Cuisine`, a `Difficulty` enum, and a typed
`RecipeID`. Add an internal `RecipeMapper` to `RecipesData`; it converts a `RecipeDTO` into a
`Recipe`.

## Problem Statement / Motivation

`RecipeDTO` mirrors the DummyJSON wire format. If screens used it, every API change would
reach the UI. A domain model gives the app immutable, typed values, and the mapper becomes the
single place an API change lands.

The codelab's "done when":

1. You have decided what happens when the server sends an unknown difficulty, and a test
   proves it does not crash.
2. A function converts the network model into the domain model, and its test checks the
   title and the sum of preparation and cooking minutes.

## Proposed Solution

### Decisions made during planning

| Decision | Choice | Why |
|----------|--------|-----|
| Unknown difficulty | `Recipe.difficulty: Difficulty?`; the mapper sets `nil` and keeps the recipe | User choice. A new server value hides a badge, not a recipe. `Difficulty` keeps only `easy`, `medium`, `hard`, so a later form picker shows no "unknown". |
| Difficulty matching | Exact, through `Difficulty(rawValue:)` with raw values `"Easy"`, `"Medium"`, `"Hard"` | The codelab hint asks for a `String` raw value; DummyJSON sends title case. `"easy"` and `""` become `nil`. |
| Recipe fields | Every DTO field: `id`, `title`, `cuisine`, `totalMinutes`, `difficulty`, `ingredients`, `steps`, `imageURL`, `servings`, `rating` | User choice. `imageURL`, `servings`, and `rating` are optional, because user-created recipes will lack them. |
| Own names | `title` for `name`, one `totalMinutes` for `prepTimeMinutes + cookTimeMinutes`, `steps` for `instructions` | The codelab task; `steps` matches the feature wording (user choice). |
| `cuisine` | Non-optional `Cuisine` | User choice. The new-recipe plan decides how a form recipe gets one. |
| Image URL rule | Keep the URL only when its scheme is `https` and it has a host; otherwise `nil` | Since iOS 17 and macOS 14, `URL(string: "not a url")` returns a relative URL, not `nil`. ATS blocks plain `http`. |
| Mapper signature | `static func map(_ dto: RecipeDTO) -> Recipe`, non-throwing | Every rule above yields a value. `RecipesError` arrives with the repository, which needs it. |
| `totalMinutes` | Plain `+` | DummyJSON sends small values. |
| Conformances | `Recipe`: `Identifiable, Hashable, Sendable`. `RecipeID`, `Cuisine`: `Hashable, Sendable`. `Difficulty`: `String, Sendable` | The codelab hint; `Hashable` implies the `Equatable` AGENTS.md asks for. Only `Recipe` needs `Identifiable`, for lists. Public types need `Sendable` declared. No `Codable`: the domain knows nothing about JSON. |
| Tests | `RecipeMapperTests` only; no `RecipesDomainTests` target | User choice. The domain types hold no logic of their own, so their tests would only re-check synthesized conformances. The mapper owns the behaviour. |
| AGENTS.md | Rewrite the "every model gets a test file" rule, the `RecipesDataTests` manifest line, and "Current state and migration" | User choice; keeps the rules true after this change. |

### Shape of the package

`Packages/Recipes/Package.swift`:

```swift
// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Recipes",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "RecipesDomain", targets: ["RecipesDomain"]),
        .library(name: "RecipesData", targets: ["RecipesData"]),
    ],
    targets: [
        .target(name: "RecipesDomain"),
        .target(name: "RecipesData", dependencies: ["RecipesDomain"]),
        .testTarget(name: "RecipesDataTests", dependencies: ["RecipesData", "RecipesDomain"]),
    ]
)
```

`RecipesDataTests` declares `RecipesDomain` explicitly, because its tests build expected
`Recipe` values; a transitive import would rely on undeclared behaviour.

### Shape of the domain types

Each type lives in its own file under `Packages/Recipes/Sources/RecipesDomain/Models/`, is
`public`, has an explicit `public init` (Swift synthesizes only an `internal` memberwise
init), and carries `///` docs. Only `Recipe.swift` imports `Foundation`, for `URL`.

```swift
// RecipeID.swift
public struct RecipeID: Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
}

// Cuisine.swift
public struct Cuisine: Hashable, Sendable {
    public let name: String
    public init(name: String) { self.name = name }
}

// Difficulty.swift
public enum Difficulty: String, Sendable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"
}

// Recipe.swift
import Foundation

public struct Recipe: Identifiable, Hashable, Sendable {
    public let id: RecipeID
    public let title: String
    public let cuisine: Cuisine
    public let totalMinutes: Int
    public let difficulty: Difficulty?
    public let ingredients: [String]
    public let steps: [String]
    public let imageURL: URL?
    public let servings: Int?
    public let rating: Double?

    public init(/* every property, in this order, no default values */) { … }
}
```

Synthesized `Hashable` compares every field, so favourite state stays out of `Recipe`.

### Shape of the mapper

`Packages/Recipes/Sources/RecipesData/Mappers/RecipeMapper.swift`, `internal`:

```swift
import Foundation
import RecipesDomain

enum RecipeMapper {
    static func map(_ dto: RecipeDTO) -> Recipe {
        Recipe(
            id: RecipeID(rawValue: dto.id),
            title: dto.name,
            cuisine: Cuisine(name: dto.cuisine),
            totalMinutes: dto.prepTimeMinutes + dto.cookTimeMinutes,
            difficulty: Difficulty(rawValue: dto.difficulty),
            ingredients: dto.ingredients,
            steps: dto.instructions,
            imageURL: imageURL(from: dto.image),
            servings: dto.servings,
            rating: dto.rating
        )
    }

    private static func imageURL(from string: String) -> URL? {
        guard let url = URL(string: string), url.scheme == "https", url.host() != nil else {
            return nil
        }
        return url
    }
}
```

### Shape of the tests

`Packages/Recipes/Tests/RecipesDataTests/RecipeMapperTests.swift` builds `RecipeDTO` through
its memberwise init with a `private func makeDTO(difficulty: String = "Easy", image: String =
"https://cdn.dummyjson.com/recipe-images/1.webp") -> RecipeDTO` helper that holds the sample
recipe's values. No JSON: decoding belongs to `RecipeDTOTests`.

- `mapsEveryField`: maps the sample and compares it with one expected `Recipe`: title
  `"Classic Margherita Pizza"`, `totalMinutes: 35` (20 + 15; distinct values, so a doubled
  field fails), `difficulty` `.easy`, `cuisine` `Cuisine(name: "Italian")`, `steps` from
  `instructions`, and the `https` image URL.
- `mapsDifficulty` (parameterized over a `private struct DifficultyCase: Sendable,
  CustomTestStringConvertible`, since Swift 6 requires `Sendable` test arguments): `"Easy"` → `.easy`, `"Medium"` → `.medium`, `"Hard"` → `.hard`, `"Expert"` → `nil`,
  `"easy"` → `nil`, `""` → `nil`. Each case checks `recipe.difficulty` and that
  `recipe.title` survives. This is the "unknown difficulty does not crash" proof.
- `dropsImageURLThatIsNotHTTPSWithHost` (parameterized): `""`, `"not a url"`,
  `"/recipe-images/1.webp"`, `"http://cdn.dummyjson.com/recipe-images/1.webp"`, and
  `"https:///recipe-images/1.webp"` (scheme `https`, no host) each give `imageURL == nil`.

### Tasks

Each task is one Conventional Commit and ends with `swift test --package-path Packages/Recipes`.

- [ ] `feat: add recipe domain model and RecipeMapper`
  - **Red:** write `RecipeMapperTests.swift`; update `Package.swift` as above, with an empty
    `Sources/RecipesDomain/Models/Recipe.swift` so SwiftPM accepts the target; run. It fails
    to compile: `cannot find 'RecipeMapper' in scope`, plus the missing domain types.
  - **Green:** add `RecipeID.swift`, `Cuisine.swift`, `Difficulty.swift`, `Recipe.swift`, and
    `Mappers/RecipeMapper.swift`; run until green.
  - **Refactor:** add `///` docs to the public API; run again.
- [ ] `docs: update AGENTS.md for the recipe domain target`
  - Testing: replace "Every model, DTO, mapper, repository, and view model gets a test file
    in the matching test target." with "Every DTO, mapper, repository, and view model gets a
    test file in the matching test target, and so does any model with logic of its own.
    Plain value types need none: their tests would only re-check synthesized conformances."
  - Local package manifest: change the `RecipesDataTests` line to
    `.testTarget(name: "RecipesDataTests", dependencies: ["RecipesData", "RecipesDomain"]),`.
  - "Current state and migration": say `Packages/Recipes` holds `RecipesDomain` (models) and
    `RecipesData` (DTOs and `RecipeMapper`); `RecipesPresentation` and `Packages/APIClient`
    arrive with the plans that fill them, and `RecipesDomainTests` arrives when a domain type
    gains logic.

### Data model

```mermaid
erDiagram
    RecipeDTO ||--|| Recipe : "RecipeMapper.map"
    Recipe ||--|| RecipeID : id
    Recipe ||--|| Cuisine : cuisine
    Recipe |o--o| Difficulty : "difficulty (optional)"
    Recipe {
        RecipeID id
        String title
        Cuisine cuisine
        Int totalMinutes
        Difficulty difficulty "optional"
        StringArray ingredients
        StringArray steps
        URL imageURL "optional"
        Int servings "optional"
        Double rating "optional"
    }
```

## Technical Considerations

- **Dependency direction.** `RecipesDomain` imports only `Foundation`; `RecipesData` gains
  `RecipesDomain`.
- **Isolation.** Neither target sets default isolation, so mapping runs off the main actor.
  All domain types are `Sendable` value types.

## Success Criteria

```success-criteria
GOAL: Packages/Recipes has a RecipesDomain target with public, immutable Recipe, Cuisine, Difficulty, and RecipeID types, and an internal RecipeMapper in RecipesData converts RecipeDTO into Recipe, with tests proving the title, the summed minutes, and that unknown difficulties and non-https or hostless images become nil.

SUCCESS CRITERIA:
- The package exposes a RecipesDomain library, and RecipesData and RecipesDataTests depend on it | verify: swift package --package-path Packages/Recipes dump-package | jq -e '([.products[].name] | index("RecipesDomain") != null) and ([.targets[] | select(.name=="RecipesData") | .dependencies[] | .[][0]] | index("RecipesDomain") != null) and ([.targets[] | select(.name=="RecipesDataTests") | .dependencies[] | .[][0]] | index("RecipesDomain") != null)'
- RecipesDomain imports nothing but Foundation and knows nothing about coding | verify: test -d Packages/Recipes/Sources/RecipesDomain/Models && ! (grep -rh '^import ' Packages/Recipes/Sources/RecipesDomain | grep -vqx 'import Foundation') && ! (grep -rhv '^[[:space:]]*//' Packages/Recipes/Sources/RecipesDomain | grep -qE 'Codable|Decodable|Encodable|CodingKey')
- The four domain types are public with the declared conformances | verify: d=Packages/Recipes/Sources/RecipesDomain/Models; grep -q '^public struct Recipe: Identifiable, Hashable, Sendable' $d/Recipe.swift && grep -q '^public struct RecipeID: Hashable, Sendable' $d/RecipeID.swift && grep -q '^public struct Cuisine: Hashable, Sendable' $d/Cuisine.swift && grep -q '^public enum Difficulty: String, Sendable' $d/Difficulty.swift
- Recipe uses the app's own names and an optional difficulty | verify: f=Packages/Recipes/Sources/RecipesDomain/Models/Recipe.swift; grep -q 'public let title: String' $f && grep -q 'public let totalMinutes: Int' $f && grep -q 'public let steps: \[String\]' $f && grep -q 'public let difficulty: Difficulty?' $f && ! grep -qE 'let (name|prepTimeMinutes|cookTimeMinutes|instructions)\b' $f
- RecipeMapper is internal and has no force unwrap | verify: f=Packages/Recipes/Sources/RecipesData/Mappers/RecipeMapper.swift; grep -q '^enum RecipeMapper' $f && ! grep -qE 'try!|[]A-Za-z0-9_)"]!([^=]|$)' $f
- RecipeMapperTests covers the title, the summed minutes, unknown difficulty, and non-https or hostless images | verify: f=Packages/Recipes/Tests/RecipesDataTests/RecipeMapperTests.swift; grep -q '"Classic Margherita Pizza"' $f && grep -qE 'totalMinutes(: | == )35' $f && grep -q '"Expert"' $f && grep -q '"not a url"' $f && grep -q 'http://cdn.dummyjson.com' $f && grep -q 'https:///' $f
- AGENTS.md states the new test rule, the new manifest line, and the new package state | verify: tr '\n' ' ' < AGENTS.md | tr -s ' ' | grep -q 'Plain value types need none' && grep -qF 'dependencies: ["RecipesData", "RecipesDomain"]' AGENTS.md && ! grep -q 'exists with the `RecipesData` target only' AGENTS.md
- The app target and Xcode project stay untouched | verify: git diff --quiet fead93a -- Cookbook_ios Cookbook_ios.xcodeproj && test -z "$(git status --porcelain -- Cookbook_ios Cookbook_ios.xcodeproj)"
- Package tests pass on the Mac | verify: swift test --package-path Packages/Recipes

NON-GOALS:
- RecipesError, the repository protocol, and DefaultRecipesRepository.
- Mapping a page (`[RecipeDTO]`) and pagination.
- A RecipesDomainTests target; it arrives when a domain type gains logic.
- Overflow or negative minutes, out-of-range servings or rating, and uppercase URL schemes (`"HTTPS://…"` becomes nil).
- Normalizing title or cuisine strings.
- An ID scheme for on-device recipes, and how a form recipe gets a cuisine.
- RecipesPresentation, APIClient, and linking the package into the app.

VERIFICATION COMMAND: swift package --package-path Packages/Recipes dump-package | jq -e '([.products[].name] | index("RecipesDomain") != null) and ([.targets[] | select(.name=="RecipesData") | .dependencies[] | .[][0]] | index("RecipesDomain") != null) and ([.targets[] | select(.name=="RecipesDataTests") | .dependencies[] | .[][0]] | index("RecipesDomain") != null)' && test -d Packages/Recipes/Sources/RecipesDomain/Models && ! (grep -rh '^import ' Packages/Recipes/Sources/RecipesDomain | grep -vqx 'import Foundation') && ! (grep -rhv '^[[:space:]]*//' Packages/Recipes/Sources/RecipesDomain | grep -qE 'Codable|Decodable|Encodable|CodingKey') && grep -q '^public struct Recipe: Identifiable, Hashable, Sendable' Packages/Recipes/Sources/RecipesDomain/Models/Recipe.swift && grep -q '^public struct RecipeID: Hashable, Sendable' Packages/Recipes/Sources/RecipesDomain/Models/RecipeID.swift && grep -q '^public struct Cuisine: Hashable, Sendable' Packages/Recipes/Sources/RecipesDomain/Models/Cuisine.swift && grep -q '^public enum Difficulty: String, Sendable' Packages/Recipes/Sources/RecipesDomain/Models/Difficulty.swift && grep -q 'public let title: String' Packages/Recipes/Sources/RecipesDomain/Models/Recipe.swift && grep -q 'public let totalMinutes: Int' Packages/Recipes/Sources/RecipesDomain/Models/Recipe.swift && grep -q 'public let steps: \[String\]' Packages/Recipes/Sources/RecipesDomain/Models/Recipe.swift && grep -q 'public let difficulty: Difficulty?' Packages/Recipes/Sources/RecipesDomain/Models/Recipe.swift && ! grep -qE 'let (name|prepTimeMinutes|cookTimeMinutes|instructions)\b' Packages/Recipes/Sources/RecipesDomain/Models/Recipe.swift && grep -q '^enum RecipeMapper' Packages/Recipes/Sources/RecipesData/Mappers/RecipeMapper.swift && ! grep -qE 'try!|[]A-Za-z0-9_)"]!([^=]|$)' Packages/Recipes/Sources/RecipesData/Mappers/RecipeMapper.swift && grep -q '"Classic Margherita Pizza"' Packages/Recipes/Tests/RecipesDataTests/RecipeMapperTests.swift && grep -qE 'totalMinutes(: | == )35' Packages/Recipes/Tests/RecipesDataTests/RecipeMapperTests.swift && grep -q '"Expert"' Packages/Recipes/Tests/RecipesDataTests/RecipeMapperTests.swift && grep -q '"not a url"' Packages/Recipes/Tests/RecipesDataTests/RecipeMapperTests.swift && grep -q 'http://cdn.dummyjson.com' Packages/Recipes/Tests/RecipesDataTests/RecipeMapperTests.swift && grep -q 'https:///' Packages/Recipes/Tests/RecipesDataTests/RecipeMapperTests.swift && tr '\n' ' ' < AGENTS.md | tr -s ' ' | grep -q 'Plain value types need none' && grep -qF 'dependencies: ["RecipesData", "RecipesDomain"]' AGENTS.md && ! grep -q 'exists with the `RecipesData` target only' AGENTS.md && git diff --quiet fead93a -- Cookbook_ios Cookbook_ios.xcodeproj && test -z "$(git status --porcelain -- Cookbook_ios Cookbook_ios.xcodeproj)" && swift test --package-path Packages/Recipes
```

## Success Metrics

Codelab task 2.2 is complete: both "done when" items hold, and a future DummyJSON rename
touches only `RecipeDTO` and `RecipeMapper`.

## Dependencies & Risks

- **Builds on** the committed DTOs (`1914506`, `d5d2ad8`). Commit this plan file before
  `/build`; it is the only untracked file.
- **`RecipeID` wraps an `Int`.** On-device recipes will need IDs that cannot collide with
  server IDs. Keep `rawValue` out of presentation code, so the local-recipes plan can change
  the representation.

## References & Research

- Codelab practice, phase 2, task 2.2 "Domain model", and the "Data modeling" lessons:
  `~/Documents/Native Mobile Codelab/Native Mobile Codelab.html#practice`
- Network model this builds on: `Packages/Recipes/Sources/RecipesData/DTOs/RecipeDTO.swift`,
  `docs/plan/2026-11-23-feat-recipe-network-dtos-plan.md`
- Conventions: `AGENTS.md` (layer rules, domain and data conventions, testing, TDD)
- `URL(string:)` parsing since iOS 17:
  https://developer.apple.com/documentation/foundation/url/init(string:)
- DummyJSON recipes: https://dummyjson.com/docs/recipes
