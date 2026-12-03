---
title: "feat: add recipe data layer"
type: feat
date: 2026-12-02
---

## feat: add recipe data layer - Standard

## Overview

Build the offline-first data layer of Cookbook: a generic `APIClient` package, a remote data
source that pages through DummyJSON, a SwiftData store, the `RecipesRepository` contract with its
real and in-memory implementations, and the "favourites only" setting. When this plan merges, a
caller can refresh all 50 recipes, read them sorted by title as a stream, favourite one, and add
its own, all with `swift test` on the Mac. No screen exists yet.

This is plan 1 of 5 that finish the codelab "Practice" section (see [Build order](#build-order)).

## Problem Statement / Motivation

`RecipesData` holds DTOs and a mapper, and nothing reads or writes. The presentation layer
needs one contract it can depend on, and the user needs the app to work offline after the first
download. Building the contract, the network path, and the store together keeps the
offline-first rule ("every read comes from the database") in one reviewable place.

## Proposed Solution

```text
RecipesPresentation ──► RecipesDomain ◄── RecipesData ──► APIClient
                         RecipesRepository                 SwiftData (internal)
                         InMemoryRecipesRepository
```

- **`APIClient`** (new shared package): HTTPS-only `GET` with an injectable transport. It knows
  nothing about recipes.
- **`RecipesRemoteDataSource`**: asks `APIClient` for one page (`limit`, `skip`) and decodes
  `RecipesPageDTO`.
- **`RecipesStore`**: a `@ModelActor` over SwiftData. It stores recipes and cuisines, streams
  recipes sorted by title, and writes favourites, server batches, and user recipes.
- **`DefaultRecipesRepository`**: `refresh()` downloads every page, then writes once; reads come
  from the store.
- **`InMemoryRecipesRepository`** (in `RecipesDomain`): the fake that previews, presentation
  tests, and UI tests share.
- **`RecipeSettings`**: the "favourites only" choice, backed by `UserDefaults`.

### Decisions made during planning

| Decision | Choice | Why |
|----------|--------|-----|
| Where the URL lives | `RecipesRemoteDataSource` owns the path `/recipes` and the `limit` and `skip` names; `APIClient` receives the base URL | AGENTS.md: shared packages never mention a feature. The codelab's "one type that knows the URL" is the data source. |
| Transport | `APIClient.Transport`, an `async throws` closure from `URLRequest` to `(Data, URLResponse)`, defaulting to `URLSession.shared` | Tests inject a closure; no `URLProtocol` subclass or global mutable stub state under Swift 6. |
| HTTPS | `APIClient.init` throws `APIError.insecureBaseURL` for a non-`https` base URL; the app declares no App Transport Security exception | Two guards: the code and the platform default. |
| Typed errors | `APIError` in `APIClient` (`offline`, `badStatus(Int)`, `invalidResponse`, `insecureBaseURL`); `RecipesError` in `RecipesDomain` (`offline`, `server`, `invalidData`, `storage`); the repository translates | The codelab asks for three download cases. `storage` covers a failed SwiftData save, which has no network cause. `URLSession` does not throw on a 500, so `APIClient` checks the status. |
| Paging | Fetch every page, then write once. Stop when the fetched count reaches `total`, or when a page comes back empty, and never exceed `ceil(total / limit) + 1` requests | All-or-nothing: a failure on page 2 leaves the store as it was. The cap makes a server that lies about `total` fail with `invalidData` instead of looping. |
| Page size | `limit = 20` | Matches the codelab sample; 50 recipes take 3 requests. |
| Invalid rows | The mapper drops a DTO whose `name` is blank or whose prep or cook minutes are negative, and the repository logs the count | Confirmed by the user: discard the row and keep the page. |
| Schema | `RecipesSchemaV1: VersionedSchema` with `CuisineEntity` and `RecipeEntity`, `@Attribute(.unique)` on `RecipeEntity.id` and `CuisineEntity.name` | A versioned v1 from the start lets the schema-change plan test a real v1-to-v2 migration against an on-disk store. |
| Delete rule | `CuisineEntity.recipes` uses `.deny` | The app never deletes a cuisine, and `.deny` guarantees a stray delete cannot remove user recipes. A test proves it. |
| Lists in the store | `ingredients` and `steps` stored as `[String]` attributes | SwiftData persists `Codable` arrays inline. Two extra tables would add joins for lists the app only reads whole. |
| User-recipe ids | `min(existing ids, 0) - 1`, computed inside the store actor | Server ids are 1 to 50, so negative ids cannot collide. The actor serializes saves. |
| User-recipe cuisine | The fixed cuisine `Other` | The form has no cuisine field (title, minutes, difficulty, ingredients). |
| Upsert | A server batch updates recipes by `id`, keeps `isFavorite`, and never touches rows with `isUserCreated == true` or recipes missing from the batch | "User recipes are not deleted or overwritten by a refresh." A recipe that disappears upstream stays. |
| Stream | `recipes()` returns an `AsyncStream<[Recipe]>` that emits the current list, then again after every write. The store holds one dictionary of continuations, keyed by a subscriber id and removed in `onTermination`; each save re-reads the sorted list and yields it to every subscriber | The data layer has no `@Query`. One owner of the continuations keeps emissions ordered. |
| `RecipeDraft` | Created here as plain fields: `title: String`, `minutes: Int?`, `difficulty: Difficulty`, `ingredients: [String]`; the domain-logic plan adds `validation` and makes `add` reject an invalid draft | `RecipesRepository.add(_:)` takes it, so the type must exist before the repository. Validation is separate logic with its own tests. |
| Fake location | `InMemoryRecipesRepository` in `RecipesDomain`, public | Previews, presentation tests, and the app's UI-test launch argument need one fake. Presentation may not depend on a test-support target (AGENTS.md table). |
| Setting | `RecipeSettings` protocol in `RecipesDomain`; `UserDefaultsRecipeSettings` in `RecipesData` | The view model needs the value (codelab: "UserDefaults behind a small type"). The key never leaves the data target. |

### Project facts that shape the code

- SwiftData `@Model`, `@ModelActor`, an in-memory `ModelContainer`, a sorted `FetchDescriptor`,
  and cascade deletes all pass `swift test` on macOS 14 inside a Swift 6 package (spike run on
  2026-12-02). The whole plan therefore runs without a simulator.
- Only `RecipesPresentation` defaults to `MainActor`. `RecipesData` and `RecipesDomain` stay
  nonisolated (AGENTS.md).
- Entities stay `internal`. Only the repository, the setting, and a factory are `public`.
- `RecipesError` crosses actors, so it is `Sendable` and `Equatable`.

### Data model

```mermaid
erDiagram
    CuisineEntity ||--o{ RecipeEntity : recipes
    CuisineEntity {
        String name PK
    }
    RecipeEntity {
        Int id PK
        String title
        Int totalMinutes
        String difficulty
        StringArray ingredients
        StringArray steps
        String imageURL
        Int servings
        Double rating
        Bool isFavorite
        Bool isUserCreated
    }
```

### Repository contract

```swift
public protocol RecipesRepository: Sendable {
    /// The recipes sorted by title; emits the current list, then again after every write.
    func recipes() -> AsyncStream<[Recipe]>
    /// One recipe, or `nil` when the id is unknown.
    func recipe(id: RecipeID) async throws -> Recipe?
    /// Downloads every page and saves them once; throws a `RecipesError`. Stored recipes stay readable on failure.
    func refresh() async throws
    func setFavorite(_ isFavorite: Bool, for id: RecipeID) async throws
    /// Inserts a user recipe with the next negative id and the cuisine `Other`.
    func add(_ draft: RecipeDraft) async throws -> Recipe
}
```

The presentation plan depends on exactly these five methods.

## Technical Considerations

- **Architecture.** `RecipesData` gains a dependency on `APIClient` and on SwiftData (a system
  framework, no package). `RecipesDomain` stays free of both.
- **Concurrency.** The store is an actor; `DefaultRecipesRepository` is a `Sendable` struct that
  holds the store and the data source. No `@unchecked Sendable`.
- **Security.** HTTPS only, no credentials, no keys. The recipe image URLs already pass the
  mapper's `https` check.
- **Failure behavior.** A refresh that fails leaves the stored recipes readable;
  `refresh()` throws the typed `RecipesError` and the stream keeps its last value.
- **Cancellation.** Every call is `async` and cooperative; cancelling the refresh task cancels
  the in-flight request, and nothing is written.

## Implementation Phases

### Phase 1: APIClient package

- **Status:** Done
- **Scope:** Create `Packages/APIClient` with an HTTPS-only `get` over an injectable transport and the `APIError` type, tested with stubbed responses.
- **Files touched:** `Packages/APIClient/Package.swift`, `Packages/APIClient/Sources/APIClient/APIClient.swift`, `Packages/APIClient/Sources/APIClient/APIError.swift`, `Packages/APIClient/Tests/APIClientTests/APIClientTests.swift`
- **Acceptance criteria:** A stubbed 200 response returns its bytes; `path` and the query items reach the request URL; a 500 throws `APIError.badStatus(500)`; `URLError.notConnectedToInternet` throws `APIError.offline`; a non-HTTP response throws `APIError.invalidResponse`; an `http` base URL throws `APIError.insecureBaseURL`.
- **Validation:** `swift test --package-path Packages/APIClient`

### Phase 2: Remote data source and paging fields

- **Status:** Done
- **Scope:** Add `total`, `skip`, and `limit` to `RecipesPageDTO` and create `RecipesRemoteDataSource` with `fetchPage(limit:skip:)`.
- **Files touched:** `Packages/Recipes/Package.swift`, `Packages/Recipes/Sources/RecipesData/DTOs/RecipesPageDTO.swift`, `Packages/Recipes/Sources/RecipesData/DataSources/RecipesRemoteDataSource.swift`, `Packages/Recipes/Tests/RecipesDataTests/RecipesPageDTOTests.swift`, `Packages/Recipes/Tests/RecipesDataTests/RecipesRemoteDataSourceTests.swift`
- **Acceptance criteria:** A stubbed page decodes into `RecipesPageDTO` with `total`; `limit` and `skip` arrive in the request URL; the sample JSON still decodes.
- **Validation:** `swift test --package-path Packages/Recipes`

### Phase 3: Typed errors

- **Status:** Done
- **Scope:** Add `RecipesError` to the domain and an internal translation from `APIError` and `DecodingError` in the data target.
- **Files touched:** `Packages/Recipes/Sources/RecipesDomain/Repositories/RecipesError.swift`, `Packages/Recipes/Sources/RecipesData/Errors/RecipesError+Translation.swift`, `Packages/Recipes/Tests/RecipesDataTests/RecipesErrorTranslationTests.swift`
- **Acceptance criteria:** Three tests, each matching the exact case: no connection → `.offline`, a 500 response → `.server`, malformed JSON → `.invalidData`. A `RecipesError` passed through the translation comes out unchanged.
- **Validation:** `swift test --package-path Packages/Recipes`

### Phase 4: Database schema

- **Status:** Done
- **Scope:** Add `isFavorite` and `isUserCreated` to `Recipe` (defaulted to `false`), `RecipeDraft` without validation, the `RecipesSchemaV1` entities with the `.deny` rule, a `CurrentSchema` typealias, and one container factory (`makeRecipesContainer(inMemory:)`) that every store creation goes through, so a later migration plan has one place to wire.
- **Files touched:** `Packages/Recipes/Sources/RecipesDomain/Models/Recipe.swift`, `Packages/Recipes/Sources/RecipesDomain/Models/RecipeDraft.swift`, `Packages/Recipes/Sources/RecipesData/Persistence/RecipesSchemaV1.swift`, `Packages/Recipes/Sources/RecipesData/Persistence/RecipesContainer.swift`, `Packages/Recipes/Tests/RecipesDataTests/RecipesSchemaTests.swift`
- **Acceptance criteria:** On an in-memory container, a cuisine with two recipes saves and reads back; deleting that cuisine throws and leaves both recipes; the existing mapper tests pass unchanged.
- **Validation:** `swift test --package-path Packages/Recipes`

### Phase 5: Reads and writes

- **Status:** Done
- **Scope:** Create the `RecipesStore` actor with the sorted stream, lookup by id, batch upsert, favourite flag, and user-recipe insert.
- **Files touched:** `Packages/Recipes/Sources/RecipesData/Persistence/RecipesStore.swift`, `Packages/Recipes/Sources/RecipesData/Persistence/RecipeEntity+Domain.swift`, `Packages/Recipes/Tests/RecipesDataTests/RecipesStoreTests.swift`
- **Acceptance criteria:** Marking a recipe as favourite, then saving the server batch again, leaves it a favourite; a refresh keeps user recipes untouched; the stream emits the title-sorted list first and again after each write; two inserted user recipes get ids `-1` and `-2`; a consumer that stops iterating is released from the store (the continuation is removed in `onTermination`).
- **Validation:** `swift test --package-path Packages/Recipes`

### Phase 6: Repository and fake

- **Status:** Done
- **Scope:** Define `RecipesRepository` (see [Repository contract](#repository-contract)), implement `DefaultRecipesRepository` (paged, all-or-nothing refresh) and `InMemoryRecipesRepository(recipes:)` with a shared `Recipe.samples` fixture for previews, tests, and the UI-test seed, and add the row-dropping rule to the mapper.
- **Files touched:** `Packages/Recipes/Package.swift`, `Packages/Recipes/Sources/RecipesDomain/Repositories/RecipesRepository.swift`, `Packages/Recipes/Sources/RecipesDomain/Repositories/InMemoryRecipesRepository.swift`, `Packages/Recipes/Sources/RecipesDomain/Models/Recipe+Samples.swift`, `Packages/Recipes/Sources/RecipesData/Repositories/DefaultRecipesRepository.swift`, `Packages/Recipes/Sources/RecipesData/Repositories/DefaultRecipesRepository+Live.swift`, `Packages/Recipes/Sources/RecipesData/Mappers/RecipeMapper.swift`, `Packages/Recipes/Tests/RecipesDataTests/DefaultRecipesRepositoryTests.swift`, `Packages/Recipes/Tests/RecipesDataTests/RecipeMapperTests.swift`, `Packages/Recipes/Tests/RecipesDomainTests/InMemoryRecipesRepositoryTests.swift`
- **Acceptance criteria:** A stubbed API serving three pages (20, 20, 10 recipes) yields 50 recipes from the repository; when page 2 fails, the store keeps its earlier content and `refresh()` throws the exact `RecipesError`; a server that reports `total: 50` but returns empty pages stops and throws `.invalidData`; a blank-name row is dropped and the rest of its page saves; the public `live` factory builds a repository over an in-memory store.
- **Validation:** `swift test --package-path Packages/Recipes`

### Phase 7: The favourites-only setting

- **Status:** Done
- **Scope:** Add `RecipeSettings` and its `UserDefaults` implementation, then update `AGENTS.md` for the new packages and targets (a separate `docs:` commit).
- **Files touched:** `Packages/Recipes/Sources/RecipesDomain/Repositories/RecipeSettings.swift`, `Packages/Recipes/Sources/RecipesData/DataSources/UserDefaultsRecipeSettings.swift`, `Packages/Recipes/Tests/RecipesDataTests/UserDefaultsRecipeSettingsTests.swift`, `AGENTS.md`
- **Acceptance criteria:** A value written through one `UserDefaultsRecipeSettings` instance reads back from a second instance on the same suite; the default is `false`; `AGENTS.md` describes the new targets and the current state.
- **Validation:** `swift test --package-path Packages/Recipes && swift test --package-path Packages/APIClient`

## Success Criteria

```success-criteria
GOAL: The Recipes package refreshes all DummyJSON recipes through a new HTTPS-only APIClient package, stores them in SwiftData, and serves them sorted by title as a stream through a RecipesRepository contract, with favourites, user recipes, and the favourites-only setting persisted, all verified by swift test on the Mac.

SUCCESS CRITERIA:
- The APIClient package follows the AGENTS.md tools version and platforms, and mentions no recipe | verify: grep -q '^// swift-tools-version: 6.2' Packages/APIClient/Package.swift && grep -qF '.iOS(.v17), .macOS(.v14)' Packages/APIClient/Package.swift && ! grep -rqi 'recipe' Packages/APIClient/Sources
- RecipesData depends on APIClient and RecipesDomain; RecipesDomain imports neither persistence nor networking | verify: grep -q '"APIClient"' Packages/Recipes/Package.swift && ! grep -rEq '^(@testable |public |internal |package )?import (SwiftData|SwiftUI|APIClient|RecipesData)' Packages/Recipes/Sources/RecipesDomain
- The app talks HTTPS only: the client rejects an `http` base URL and the project declares no App Transport Security key | verify: grep -q 'insecureBaseURL' Packages/APIClient/Sources/APIClient/APIClient.swift && ! grep -rq 'NSAppTransportSecurity' Cookbook_ios Cookbook_ios.xcodeproj
- A test gets a page of recipes from a stubbed response with no real network, and checks that `limit` and `skip` reach the URL | verify: swift test list --package-path Packages/Recipes | grep -q RecipesRemoteDataSourceTests && swift test --package-path Packages/Recipes --filter RecipesRemoteDataSourceTests
- Three tests cover the typed errors: no connection, a 500 response, and malformed JSON | verify: swift test list --package-path Packages/Recipes | grep -q RecipesErrorTranslationTests && swift test --package-path Packages/Recipes --filter RecipesErrorTranslationTests
- A test on an in-memory database stores a cuisine with two recipes and reads them back; a second test proves the `.deny` delete rule | verify: swift test list --package-path Packages/Recipes | grep -q RecipesSchemaTests && swift test --package-path Packages/Recipes --filter RecipesSchemaTests
- A favourite survives saving the server batch again, and user recipes survive a refresh | verify: swift test list --package-path Packages/Recipes | grep -q RecipesStoreTests && swift test --package-path Packages/Recipes --filter RecipesStoreTests
- A stubbed API that serves three pages yields every recipe from the repository; a mid-paging failure leaves the store unchanged and throws the exact error; a lying `total` cannot loop forever | verify: swift test list --package-path Packages/Recipes | grep -q DefaultRecipesRepositoryTests && swift test --package-path Packages/Recipes --filter DefaultRecipesRepositoryTests
- The favourites-only choice persists across instances | verify: swift test list --package-path Packages/Recipes | grep -q UserDefaultsRecipeSettingsTests && swift test --package-path Packages/Recipes --filter UserDefaultsRecipeSettingsTests
- No force unwraps or forced casts in production code | verify: ! grep -rEn '\btry!|\bas!' Packages/APIClient/Sources Packages/Recipes/Sources
- The app target and Xcode project stay untouched | verify: git diff --quiet main -- Cookbook_ios Cookbook_iosTests Cookbook_iosUITests Cookbook_ios.xcodeproj
- Both packages pass on the Mac | verify: swift test --package-path Packages/APIClient && swift test --package-path Packages/Recipes

NON-GOALS:
- Any SwiftUI view, view model, navigation, or form; the presentation plan adds them.
- Linking the packages into the Xcode project or building the app's dependency graph; the presentation plan does both.
- `RecipeDraft` validation and `CookbookStats`; the domain-logic plan adds them.
- Editing or deleting user recipes.
- Retry, backoff, or caching headers on the network path.
- Image downloading or caching.
- A `notes` field and any schema migration; the verification plan adds them.
- Localized error text: `RecipesError` carries cases, and the view picks the words.

VERIFICATION COMMAND: grep -q '^// swift-tools-version: 6.2' Packages/APIClient/Package.swift && ! grep -rqi 'recipe' Packages/APIClient/Sources && ! grep -rEq '^(@testable |public |internal |package )?import (SwiftData|SwiftUI|APIClient|RecipesData)' Packages/Recipes/Sources/RecipesDomain && grep -q 'insecureBaseURL' Packages/APIClient/Sources/APIClient/APIClient.swift && ! grep -rq 'NSAppTransportSecurity' Cookbook_ios Cookbook_ios.xcodeproj && ! grep -rEn '\btry!|\bas!' Packages/APIClient/Sources Packages/Recipes/Sources && git diff --quiet main -- Cookbook_ios Cookbook_iosTests Cookbook_iosUITests Cookbook_ios.xcodeproj && swift test --package-path Packages/APIClient && swift test --package-path Packages/Recipes
```

## Success Metrics

- Every test in this plan runs on the Mac with no simulator (`swift test` exits 0).
- A full refresh of 50 recipes issues three requests and one database write; the paging test asserts the request count.

## Dependencies & Risks

| Risk | Mitigation |
|------|------------|
| The `.deny` rule behaves differently from what the SwiftData docs suggest | Phase 4 starts with the failing test. If `.deny` cannot be tested, switch to `.nullify` and record why in this plan before continuing. **Outcome (Phase 4):** on macOS 14+ with an in-memory store, `.deny` did not throw: deleting a cuisine with two recipes saved without error, even after loading the relationship in a fresh context. Switched to `.nullify`; the test now proves a cuisine delete keeps both recipes (their `cuisine` becomes `nil`). |
| The change-stream built on continuations drops, duplicates, or leaks emissions | Phase 5 tests the exact sequence (initial list, then one emission per write) and that a cancelled consumer is released. |
| `@ModelActor` and Swift 6 strict concurrency produce diagnostics | Fix the diagnostics; do not add `@unchecked Sendable` (AGENTS.md). |
| `URLSession` follows a redirect to `http` | App Transport Security blocks it; the plan adds no exception. |
| A failed `ModelContext.save()` (disk full) | Translate to `RecipesError.storage` in one `catch`. SwiftData offers no hook to force the failure, so no test covers it; review it by hand. |
| Plan size: seven phases | Each phase commits on its own and leaves the package green; `/build` runs one phase per context window. |

Prerequisite: none. Later plans depend on this one.

## Build order

| # | Plan | Codelab phase |
|---|------|---------------|
| 1 | `2026-12-02-feat-recipe-data-layer-plan.md` (this plan) | Build the data layer |
| 2 | `2026-12-02-feat-recipe-domain-logic-plan.md` | Add the domain logic |
| 3 | `2026-12-02-feat-recipe-presentation-layer-plan.md` | Build the presentation layer |
| 4 | `2026-12-02-feat-recipe-accessibility-plan.md` | Make it accessible |
| 5 | `2026-12-02-feat-recipe-verification-plan.md` | Verify and review |

Each plan is its own pull request and starts after the previous one merges.

## References & Research

- Architecture and conventions: `AGENTS.md` (layer rules, concurrency, testing, TDD)
- Codelab "Practice", phase "Build the data layer": `Native Mobile Codelab.html#practice`
- Existing code: `Packages/Recipes/Sources/RecipesData/Mappers/RecipeMapper.swift`, `Packages/Recipes/Sources/RecipesData/DTOs/RecipesPageDTO.swift`
- DummyJSON recipes docs: https://dummyjson.com/docs/recipes
- Previous plans: `docs/plan/2026-11-23-feat-recipe-network-dtos-plan.md`, `docs/plan/2026-11-23-feat-recipe-domain-model-plan.md`
