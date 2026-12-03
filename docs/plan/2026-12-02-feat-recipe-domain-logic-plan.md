---
title: "feat: add recipe domain logic"
type: feat
date: 2026-12-02
---

## feat: add recipe domain logic - Minimal

Add the two pure business rules the screens need: the validation rule for a new recipe
(`RecipeDraft.validation`) and the header figures (`CookbookStats`). Both live in `RecipesDomain`
and run under `swift test` on the Mac, with no simulator.

This is plan 2 of 5 that finish the codelab "Practice" section. It starts after
`2026-12-02-feat-recipe-data-layer-plan.md` merges, because that plan creates `RecipeDraft`,
`Recipe.isFavorite`, and the `RecipesDomainTests` target.

## Success Criteria

```success-criteria
GOAL: RecipesDomain validates a new recipe with typed issues and computes the header statistics, both pure Swift with their own tests, and the repository refuses an invalid draft, so the presentation plan can show form errors and fill the header without logic of its own.

SUCCESS CRITERIA:
- RecipeDraft validates the title (not blank, at most 80 characters after trimming), the minutes (1 to 600), and the ingredients (at least one non-blank), and returns a typed result | verify: grep -q 'enum RecipeValidationIssue' Packages/Recipes/Sources/RecipesDomain/Validation/RecipeValidationIssue.swift && grep -q 'var validation: RecipeValidation' Packages/Recipes/Sources/RecipesDomain/Models/RecipeDraft.swift
- RecipeDraftTests has one case per rule, the boundary values (80 and 81 characters; 0, 1, 600, and 601 minutes), and a valid draft | verify: swift test list --package-path Packages/Recipes | grep -q RecipeDraftTests && swift test --package-path Packages/Recipes --filter RecipeDraftTests
- CookbookStats reports total, favourite count, and average minutes, with an average of 0 for an empty cookbook | verify: swift test list --package-path Packages/Recipes | grep -q CookbookStatsTests && swift test --package-path Packages/Recipes --filter CookbookStatsTests
- `add` throws `RecipesError.invalidDraft` for an invalid draft, in both the real and the in-memory repository | verify: grep -q 'invalidDraft' Packages/Recipes/Sources/RecipesDomain/Repositories/RecipesError.swift && grep -q 'invalidDraft' Packages/Recipes/Sources/RecipesData/Repositories/DefaultRecipesRepository.swift && swift test list --package-path Packages/Recipes | grep -q rejectsInvalidDraft
- The domain target imports no UI, persistence, or networking framework | verify: ! grep -rEq '^(@testable |public |internal |package )?import (SwiftUI|SwiftData|UIKit|Combine|APIClient)' Packages/Recipes/Sources/RecipesDomain
- Domain tests run on the Mac with no simulator | verify: swift test list --package-path Packages/Recipes | grep -q RecipesDomainTests && swift test --package-path Packages/Recipes --filter RecipesDomainTests
- The whole package still passes | verify: swift test --package-path Packages/Recipes

NON-GOALS:
- Persistence and networking. The only repository change is that `add` rejects an invalid draft.
- Any SwiftUI view, view model, or form; the presentation plan adds them.
- Localized issue messages: the rule returns typed issues and the view picks the text.
- Turning a `RecipeDraft` into a `Recipe`; the repository does that when it inserts the recipe.
- Grapheme-cluster-aware length: the limit counts Swift `Character`s after trimming.

VERIFICATION COMMAND: grep -q 'enum RecipeValidationIssue' Packages/Recipes/Sources/RecipesDomain/Validation/RecipeValidationIssue.swift && grep -q 'var validation: RecipeValidation' Packages/Recipes/Sources/RecipesDomain/Models/RecipeDraft.swift && grep -q 'invalidDraft' Packages/Recipes/Sources/RecipesDomain/Repositories/RecipesError.swift && grep -q 'invalidDraft' Packages/Recipes/Sources/RecipesData/Repositories/DefaultRecipesRepository.swift && ! grep -rEq '^(@testable |public |internal |package )?import (SwiftUI|SwiftData|UIKit|Combine|APIClient)' Packages/Recipes/Sources/RecipesDomain && swift test --package-path Packages/Recipes
```

## Context

### Decisions made during planning

| Decision | Choice | Why |
|----------|--------|-----|
| Validation result | `RecipeValidation`: `.valid` or `.invalid(Set<RecipeValidationIssue>)` | The codelab asks for "a typed result, not a message". A set reports every failing rule at once and is `Equatable`, so tests compare it directly. |
| Issues | `titleBlank`, `titleTooLong`, `minutesOutOfRange`, `noIngredients` | One case per rule. |
| Trimming | Title and ingredients are trimmed of whitespace and newlines before the checks; the 80-character limit counts the trimmed title | `"   "` is blank, and trailing spaces never push a title over the limit. |
| Minutes | `RecipeDraft.minutes` is `Int?`; `nil` fails `minutesOutOfRange` | An empty form field has no value. The data plan already declares the property. |
| Statistics | A pure `CookbookStats(recipes:)` initializer, with no use-case type | The codelab sketches a `callAsFunction` use case, but the figures need no repository: the view model already holds the recipes. Tests need no fake. |

### Project facts that shape the code

- `RecipesDomain` stays pure Swift plus Foundation (AGENTS.md).
- Public API carries `///` documentation.
- Parameterized tests use `CustomTestStringConvertible` for readable labels.
- The data plan creates `RecipeDraft` with `title`, `minutes`, `difficulty`, and `ingredients`
  and no validation. This plan adds the computed property and does not change the stored fields.

## MVP

### Tasks

Each task is one Conventional Commit and ends with `swift test --package-path Packages/Recipes`.
Work test-first: write the test, run it red, then write the code.

- [ ] `feat: add RecipeDraft validation`
  - Create `Packages/Recipes/Sources/RecipesDomain/Validation/RecipeValidation.swift` (`RecipeValidation` and `RecipeValidationIssue`)
  - Edit `Packages/Recipes/Sources/RecipesDomain/Models/RecipeDraft.swift`: add `validation`
  - Create `Packages/Recipes/Tests/RecipesDomainTests/RecipeDraftTests.swift`
- [ ] `feat: add CookbookStats`
  - Create `Packages/Recipes/Sources/RecipesDomain/Models/CookbookStats.swift`
  - Create `Packages/Recipes/Tests/RecipesDomainTests/CookbookStatsTests.swift`
- [ ] `feat: reject invalid drafts in the repository`
  - Edit `Packages/Recipes/Sources/RecipesDomain/Repositories/RecipesError.swift`: add `invalidDraft`
  - Edit `Packages/Recipes/Sources/RecipesDomain/Repositories/InMemoryRecipesRepository.swift` and `Packages/Recipes/Sources/RecipesData/Repositories/DefaultRecipesRepository.swift`: `add` checks `draft.validation` and throws `RecipesError.invalidDraft` before it writes
  - Add a `rejectsInvalidDraft` test to `InMemoryRecipesRepositoryTests` and to `DefaultRecipesRepositoryTests`; each also asserts that nothing was stored
- [ ] `docs: update AGENTS.md for the domain logic`
  - Update "Current state and migration"

### Shape of the types

```swift
// RecipeValidation.swift
public enum RecipeValidationIssue: Hashable, Sendable {
    case titleBlank, titleTooLong, minutesOutOfRange, noIngredients
}

public enum RecipeValidation: Equatable, Sendable {
    case valid
    case invalid(Set<RecipeValidationIssue>)
}
```

```swift
// RecipeDraft.swift: added to the type the data plan created
public var validation: RecipeValidation { /* trimmed checks, one issue per failed rule */ }
```

```swift
// CookbookStats.swift
public struct CookbookStats: Equatable, Sendable {
    public let totalRecipes: Int
    public let favoriteCount: Int
    public let averageMinutes: Double   // 0 when there are no recipes

    public init(recipes: [Recipe])
}
```

### Shape of the tests

**`RecipeDraftTests`** (`@Suite struct RecipeDraftTests`):

- A valid draft returns `.valid`.
- Parameterized cases, each expecting the exact `.invalid([...])` set or `.valid`:
  - title `""`, `"   "`, and `"\n"` → `[.titleBlank]`
  - title of 80 characters → `.valid`; 81 characters → `[.titleTooLong]`; 80 characters plus surrounding spaces → `.valid`
  - minutes `nil`, 0, and 601 → `[.minutesOutOfRange]`; 1 and 600 → `.valid`
  - ingredients `[]` and `["", "  "]` → `[.noIngredients]`; `["", "Flour"]` → `.valid`
- One test with every rule broken expects all four issues.

**`CookbookStatsTests`** (`@Suite struct CookbookStatsTests`):

- An empty list yields total 0, favourites 0, average 0.
- Three recipes of 10, 20, and 60 minutes with one favourite yield 3, 1, and 30.

## References

- Architecture and conventions: `AGENTS.md` (domain layer rules, testing rules, TDD)
- Codelab "Practice", phase "Add the domain logic": `Native Mobile Codelab.html#practice`
- Prerequisite: `docs/plan/2026-12-02-feat-recipe-data-layer-plan.md`
