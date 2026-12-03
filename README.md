# Codelab iOS

A SwiftUI app that lists and shows recipes from the [DummyJSON](https://dummyjson.com/recipes)
API. It is a codelab project that applies Very Good Ventures'
[Feature-First Clean Architecture](https://engineering.verygood.ventures/architecture/ffca/overview/)
to Swift, with test-driven development and compiler-enforced layer boundaries.

## Table of Contents

- [Requirements](#requirements)
- [Getting Started](#getting-started)
- [Architecture](#architecture)
- [Project Structure](#project-structure)
- [State Management](#state-management)
- [Running Tests](#running-tests)
- [Documentation](#documentation)
- [Contributing](#contributing)

## Requirements

| Tool | Version |
|------|---------|
| Xcode | 27 |
| Swift | 6 (strict concurrency, language mode 6) |
| iOS deployment target | 17.0 |
| macOS (for package tests) | 14+ |

## Getting Started

```bash
git clone https://github.com/alberto-montesdeoca/Codelab-iOS.git
cd Codelab-iOS
open Cookbook_ios.xcodeproj
```

Select the `Cookbook_ios` scheme and an iPhone simulator, then press **Run** (⌘R).

The app lists recipes from DummyJSON, caches them in SwiftData so the list works offline,
and lets you favourite a recipe, filter by favourites, add your own recipe, and read a
recipe's notes when it has any. Launch with `-UITestFake` (debug builds) to run against an
in-memory fake with no network or database.

## Architecture

Each feature is split into **domain**, **data**, and **presentation** layers. Each layer is
its own target in a local Swift package, so the compiler enforces the dependency rules
instead of a reviewer.

```text
Presentation ──► Domain ◄── Data
```

| Target | May depend on |
|--------|---------------|
| `Cookbook_ios` (app) | any feature target, any shared package |
| `RecipesDomain` | Foundation, shared packages |
| `RecipesData` | `RecipesDomain`, shared packages (`APIClient`) |
| `RecipesPresentation` | `RecipesDomain`, shared packages |

- **Presentation never depends on Data.** The app injects the repository implementation
  behind the domain protocol.
- **Shared packages never depend on a feature.**

See [AGENTS.md](AGENTS.md) for the full layer conventions.

## Project Structure

```text
Cookbook_ios/             App target: composition root only
Cookbook_iosTests/        App-level tests (need a simulator)
Cookbook_iosUITests/      UI tests: the main journey and an accessibility audit
Packages/
  Recipes/                Feature package: one target per layer
    Sources/
      RecipesDomain/      Models, repository protocols, business rules
      RecipesData/        DTOs, remote data source, SwiftData store and schema migrations,
                          mappers, repository implementation
      RecipesPresentation/ SwiftUI views and view models
    Tests/
docs/plan/                Implementation plans
```

## State Management

SwiftUI with `@Observable` view models. Each view model is a `@MainActor final class` that
receives a repository protocol through its initializer and exposes a single `state` value
(`loading`, `content`, `failed`). Views render `state` and forward user intents to the view
model; they hold no business logic. Dependencies are injected through initializers from the
composition root, which keeps view models testable with small in-test fakes.

## Running Tests

Package tests run on the Mac with no simulator:

```bash
swift test --package-path Packages/Recipes
swift test --package-path Packages/APIClient
```

App-level tests are hosted in the app and need an iOS simulator:

```bash
xcodebuild test -project Cookbook_ios.xcodeproj -scheme Cookbook_ios \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' \
  -only-testing:Cookbook_iosTests -quiet
```

UI tests launch the app with `-UITestFake` and also need a simulator:

```bash
xcodebuild test -project Cookbook_ios.xcodeproj -scheme Cookbook_ios \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' \
  -only-testing:Cookbook_iosUITests -quiet
```

The migration tests (`RecipesMigrationTests`) write an on-disk store with the frozen v1 schema,
then open it with v2 and the migration plan, which exercises the real migration path.

Tests use [Swift Testing](https://developer.apple.com/documentation/testing) (`@Test`,
`#expect`). Work is test-first: red, green, refactor.

## Documentation

- [AGENTS.md](AGENTS.md): architecture, conventions, concurrency, testing, and workflow.
- [docs/plan](docs/plan): implementation plans for each feature.

## Contributing

- Follow the [Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/).
- Use [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`,
  `refactor:`, `test:`, `chore:`), one commit per task.
- Run the package tests before opening a pull request, and the app tests before merging.
