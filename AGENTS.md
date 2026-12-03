# AGENTS.md

Guidance for AI agents and contributors working on **Cookbook_ios**, a SwiftUI app that
lists and shows recipes from the DummyJSON API (`https://dummyjson.com/recipes`).

The architecture is VGV's [Feature-First Clean Architecture](https://engineering.verygood.ventures/architecture/ffca/overview/)
translated to Swift: each feature is split into **domain**, **data**, and **presentation**
layers, and each layer is its own **target in a local Swift package**. A target can only
`import` the targets it declares as dependencies, so the compiler enforces the layer rules
instead of a reviewer.

## Toolchain and project facts

| Item | Value |
|------|-------|
| Xcode / Swift | Xcode 27, Swift 6 language mode |
| Deployment target | iOS 17.0 |
| UI | SwiftUI, `@Observable` view models |
| Tests | Swift Testing (`import Testing`, `@Test`, `#expect`); no XCTest for new unit tests |
| App target isolation | `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` (app only, not tests or packages) |
| Project files | Folder-synchronized groups: new files under `Cookbook_ios/` and `Cookbook_iosTests/` join their targets automatically. Never hand-edit the project file to add sources |

## Repository layout

```text
Cookbook_ios/                      App target: composition root only
  App/
    Cookbook_iosApp.swift          @main, builds the dependency graph
    AppDependencies.swift          creates repositories, injects them into features
Cookbook_iosTests/                 App-level tests (need a simulator)
Cookbook_iosUITests/               UI tests: favourite-filter-detail journey, list accessibility audit
Packages/
  APIClient/                       Shared: generic HTTP, knows nothing about recipes
    Package.swift
    Sources/APIClient/             APIClient (HTTPS-only GET), APIError
    Tests/APIClientTests/
  Recipes/                         Feature package: one target per layer
    Package.swift
    Sources/
      RecipesDomain/               Models, repository protocols, business rules
        Models/                    Recipe (with optional notes), RecipeID, Cuisine, Difficulty,
                                   RecipeDraft, CookbookStats,
                                   RecipeSamples
        Repositories/              RecipesRepository, InMemoryRecipesRepository, RecipesError,
                                   RecipeSettings, InMemoryRecipeSettings
        Validation/                RecipeValidation, RecipeValidationIssue
      RecipesData/                 DTOs, remote data source, SwiftData store, mappers, repository impl
        DataSources/               RecipesRemoteDataSource, UserDefaultsRecipeSettings
        DTOs/                      RecipeDTO, RecipesPageDTO
        Errors/                    RecipesErrorMapper
        Mappers/                   RecipeMapper
        Persistence/               RecipesSchemaV1 (frozen), RecipesSchemaV2 (current),
                                   RecipesMigrationPlan, RecipesStore, RecipesContainer,
                                   RecipeEntityMapper
        Repositories/              DefaultRecipesRepository (with its live factory)
      RecipesPresentation/         SwiftUI views and view models
        RecipesRootView.swift      Public entry view: NavigationSplitView over list and detail
        RecipeList/                RecipeListView, RecipeListContentView, RecipeRowView,
                                   RecipeListViewModel, RecipeListState
        RecipeDetail/              RecipeDetailView, RecipeDetailViewModel
        RecipeForm/                RecipeFormView, RecipeFormViewModel
    Tests/
      RecipesDomainTests/
      RecipesDataTests/
      RecipesPresentationTests/    View model tests (list, detail, form)
docs/plan/                         Implementation plans (/plan, /build)
```

The app target stays thin: it wires dependencies and hosts the root scene. Business logic,
networking, and screens live in packages.

## Dependency rules

Dependencies point one way. `Domain` sits at the bottom and imports no other layer.

| Target | May depend on |
|--------|---------------|
| `Cookbook_ios` (app) | any feature target, any shared package |
| `RecipesDomain` | Foundation, shared packages, other features' `*Domain` |
| `RecipesData` | its own `RecipesDomain`, other features' `*Domain`, shared packages (`APIClient`), SwiftData (system framework) |
| `RecipesPresentation` | its own `RecipesDomain`, other features' `*Domain` and `*Presentation`, shared packages |
| `APIClient` (shared) | other shared packages, external packages |

Two rules matter as much as the table:

- **Presentation never depends on Data**, its own included. The app injects the
  repository implementation behind the domain protocol.
- **Shared packages never depend on a feature.** If code mentions recipes, it belongs in
  the `Recipes` package, not in `APIClient`.

No cycles between targets. If two targets need the same thing, move it into a third target
below both.

## Local package manifest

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
```

- The `.macOS(.v14)` platform lets `swift test` run Domain and Data tests on the Mac, with
  no simulator.
- Only the presentation target defaults to `MainActor`. Domain and Data stay nonisolated, so
  decoding and networking run off the main actor.
- The package is already added to the Xcode project as a local package, and the app links
  its products (`RecipesData`, `RecipesPresentation`, and the domain they bring).
- Mark only what other targets use as `public`. Everything else stays `internal`.

## Layer conventions

### Domain (`RecipesDomain`)

- Pure Swift plus Foundation: no SwiftUI, no URLSession, no DTOs.
- Models are immutable `struct`s that conform to `Sendable`, `Equatable`, and, when lists
  need it, `Identifiable`. Use real types: `URL` for images, an `enum Difficulty` for
  difficulty, `Duration` or minutes for times.
- Repository contracts are protocols: `public protocol RecipesRepository: Sendable`, with
  `async throws` methods that return domain models.
- Domain errors are a domain `enum` (`RecipesError`), never `URLError` or `DecodingError`.

### Data (`RecipesData`)

- **DTOs** mirror the wire format. Property names match the API keys (no `CodingKeys` when
  the API already uses camelCase), declare only the fields the app uses, conform to
  `Decodable` and `Sendable`, and stay `internal` to the Data target.
- **Remote data source** wraps `APIClient`: builds requests and decodes DTOs with a plain
  `JSONDecoder`.
- **Mappers** convert DTO to domain model and own every conversion and validation, such as
  `String` to `URL` and `String` to `Difficulty`. A mapper throws or drops invalid data
  explicitly; it never force-unwraps.
- **Repository implementation** (`DefaultRecipesRepository`) conforms to the domain
  protocol, calls the data source, maps DTOs, and translates transport and decoding errors
  into the domain error.

### Presentation (`RecipesPresentation`)

- One folder per screen: `RecipeList/`, `RecipeDetail/`, each with a `View` and a
  `ViewModel`.
- View models are `@Observable final class`es on the main actor. They receive the
  repository protocol through their initializer and expose one `state` value:

  ```swift
  enum RecipeListState: Equatable {
      case loading
      case content(RecipeListContent)
      case failed(RecipesError)
  }
  ```

- Views render `state` and forward user intents to view model methods. Views hold no
  business logic and never call a repository directly.
- Provide `#Preview`s backed by an in-memory fake repository.
- Accessibility rules for every view:
  - Combine the text of a row into one element (`.accessibilityElement(children: .combine)`); an
    icon-only button gets an explicit label and, for a toggle, `accessibilityValue` and `.isToggle`.
  - Section titles carry `.isHeader`; decorative images use `.accessibilityHidden(true)`.
  - Text uses system text styles only, never `.font(.system(size:))`. Branch on
    `dynamicTypeSize.isAccessibilitySize` to stack a layout vertically, and use `@ScaledMetric`
    for sizes that must grow with text.
  - Use system colors and semantic styles (`.red`, `.secondary`), never a hard-coded RGB or hex colour.
    Errors carry an icon as well as `.red`, so colour is not the only signal.
  - Post `AccessibilityNotification.Announcement(...).post()` for results the user cannot see
    (a saved recipe, a failed refresh). Move focus after a failed Save with
    `@AccessibilityFocusState` next to `@FocusState`.

### App (`Cookbook_ios`)

- The composition root: create `APIClient`, then `DefaultRecipesRepository`, then inject it
  into the presentation entry view.
- Owns navigation between features, environment configuration, and the bundle identifier.

## Concurrency

- Swift 6 strict concurrency is on. Fix data-race diagnostics; do not silence them with
  `@unchecked Sendable` or `nonisolated(unsafe)` without a written justification.
- Declare `Sendable` explicitly on types that cross actors (DTOs, models, repository
  protocols) so the compiler checks the contract where the type is defined.
- Code in the app target is `@MainActor` by default. Types that must work off the main
  actor and live in the app target need `nonisolated`.

## Testing

- Every DTO, mapper, repository, and view model gets a test file in the matching test
  target, and so does any model with logic of its own. Plain value types need none: their
  tests would only re-check synthesized conformances.
- Use Swift Testing: `@Suite`, `@Test`, `#expect`, `#require`, parameterized tests with
  `arguments:`. Give parameterized cases readable labels (`CustomTestStringConvertible`).
- Failure tests check the exact error, not only its type: capture the value returned by
  `#expect(throws:)` and match the case.
- Fake dependencies with small in-test types that conform to the domain protocol. No
  mocking frameworks.
- Keep JSON fixtures as raw string literals (`#"""…"""#`) next to the tests that use them.

### Test-driven development

Work test-first, one unit at a time:

1. **Red.** Write the test before the code and run it. It must fail for the expected
   reason, such as `cannot find 'RecipeDTO' in scope` or a failed `#expect`. If SwiftPM
   rejects a target with no sources, add the source file empty and run again.
2. **Green.** Write the smallest production code that makes the test pass, without
   changing the test. If the test itself is wrong (it does not compile on its own, or it
   checks the wrong thing), stop and agree the fix before editing it.
3. **Refactor.** Clean up with the tests green, then run them again.

### Commands

```bash
# Package tests: run on the Mac, no simulator needed
swift test --package-path Packages/Recipes
swift test --package-path Packages/APIClient

# App-level unit tests: hosted in the app, so they need an iOS simulator
xcodebuild test -project Cookbook_ios.xcodeproj -scheme Cookbook_ios \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' \
  -only-testing:Cookbook_iosTests -quiet

# UI tests: launch the app with -UITestFake (in-memory fake, no network or database)
xcodebuild test -project Cookbook_ios.xcodeproj -scheme Cookbook_ios \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' \
  -only-testing:Cookbook_iosUITests -quiet
```

Use a simulator name that exists on your machine (`xcrun simctl list devices available`). After
changing a package, if `xcodebuild test` reports a missing member of a package type, run
`xcodebuild build` once with the same destination and test again: the first test build can
use a stale package module.

UI tests find elements by visible text or accessibility label, never by an accessibility
identifier. A favourite button is a toggle, so XCUITest exposes it as a switch. A list row's
text is one combined element: match it with `label BEGINSWITH "<title>,"`.

Run package tests first; they give feedback in seconds. Run the app tests before you open a
pull request.

## Code style

- Follow the [Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/).
- Types are `UpperCamelCase`; one primary type per file, and the file is named after it.
  File names never contain `+`: an extension file is named after the type it extends plus its purpose
  (`RecipesErrorMessage.swift`, not `RecipesError+Message.swift`).
- Suffix by role: `…DTO`, `…Repository`, `…DataSource`, `…Mapper`, `…View`, `…ViewModel`.
- No force unwraps (`!`) or `try!` in production code.
- Prefer `let`, value types, and `final class` when a reference type is needed.
- Document `public` API with `///` comments.

## Workflow

- Commits follow Conventional Commits (`feat:`, `fix:`, `refactor:`, `test:`, `chore:`),
  one commit per task.
- Plans live in `docs/plan/` and are built with `/build`; do not add features a plan does
  not list.

## Current state and migration

`Packages/APIClient` exists (`APIClient`, `APIError`). `Packages/Recipes` holds two
targets plus tests:

- `RecipesDomain`: the models, `RecipesRepository`, `InMemoryRecipesRepository`,
  `RecipesError`, `RecipeDraft`, `RecipeSettings`, `InMemoryRecipeSettings`, and `RecipeSamples`, plus the domain
  logic: `RecipeDraft.validation` (typed `RecipeValidation` issues), `CookbookStats` (the
  header figures), and `add` throwing `RecipesError.invalidDraft` for an invalid draft.
- `RecipesData`: the remote data source, DTOs, `RecipeMapper`, `RecipeEntityMapper`, the SwiftData schema, store,
  and container factory, `DefaultRecipesRepository`, `RecipesErrorMapper`, and
  `UserDefaultsRecipeSettings`. The SwiftData schema is versioned: `RecipesSchemaV1` is frozen
  (never edit it), `RecipesSchemaV2` adds the optional `notes`, and `RecipesMigrationPlan` holds
  one lightweight stage. Every app store goes through `makeRecipesContainer`, which passes the plan; the v1 fixture in
  `RecipesMigrationTests` is the one exception.
  A new schema change adds `RecipesSchemaV3`, a stage, and a migration test that opens a real
  on-disk store (an in-memory store never migrates). Nothing in the app writes `notes` yet; the
  detail screen shows it when present.
- `RecipesDomainTests` and `RecipesDataTests` cover them.

- `RecipesPresentation`: `RecipesRootView` (the public entry, which takes a repository and
  settings behind their domain protocols) and one folder per screen, each with a view and an
  `@Observable` view model: the list (stats header, favourites filter, refresh banner, Add
  button), the detail, and the new-recipe form (shown as a sheet from the list). The list
  content view renders values and callbacks only and carries the list previews. It imports
  only `RecipesDomain`, never the data layer, and defaults to `MainActor`.
- `RecipesDomainTests`, `RecipesDataTests`, and `RecipesPresentationTests` cover them.

The app target links the `Recipes` and `APIClient` packages. `Cookbook_iosApp` builds
`AppDependencies`, which is the only file that names `DefaultRecipesRepository` and injects
the repository and `UserDefaultsRecipeSettings` into `RecipesRootView`. In DEBUG builds,
the launch argument `-UITestFake` makes `AppDependencies` use `InMemoryRecipesRepository.uiTestFake()`
(the samples with no favourites) and `InMemoryRecipeSettings` instead, so UI tests and previews need no network or database.
Release builds compile that branch out. Swapping the real repository for the fake is a
change in `AppDependencies.init(arguments:)` only.

New domain, data, and presentation code goes straight into the package.
