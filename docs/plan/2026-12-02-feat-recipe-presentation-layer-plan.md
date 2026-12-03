---
title: "feat: add recipe presentation layer"
type: feat
date: 2026-12-02
---

## feat: add recipe presentation layer - Standard

## Overview

Build every screen of Cookbook and connect them to the data layer: the list with its header and
favourites filter, the detail screen, the new-recipe form, and an adaptive two-pane layout. The
app target builds the dependency graph once, and swapping the real repository for the fake is a
one-line change. When this plan merges, the app runs end to end, online and offline.

This is plan 3 of 5 that finish the codelab "Practice" section. It starts after
`2026-12-02-feat-recipe-domain-logic-plan.md` merges.

## Problem Statement / Motivation

The data and domain layers have no consumer. Without screens, the user cannot browse, favourite,
or add recipes, and `ContentView` is still the Xcode template. The architecture also needs its
first proof that Presentation depends on Domain only, with the app injecting the real repository.

## Proposed Solution

```text
Cookbook_ios (app)                RecipesPresentation              RecipesDomain
AppDependencies  ── injects ──►   RecipesRootView                  RecipesRepository (protocol)
  DefaultRecipesRepository          RecipeListView + ViewModel       RecipeSettings (protocol)
  or InMemory fake                  RecipeDetailView + ViewModel     InMemoryRecipesRepository
                                    RecipeFormView + ViewModel
```

- **`RecipesPresentation`** (new target): `@MainActor` by default, depends on `RecipesDomain`
  only (AGENTS.md).
- **View models**: `@Observable final class`, one `state` value with `private(set)`, the
  repository and settings protocols injected through the initializer, no UI import.
- **Views**: an outer view connects to the view model; an inner content view takes values and
  callbacks, so previews need no repository.
- **Navigation**: one `NavigationSplitView` with a typed `RecipeID?` selection. It shows two panes
  on a wide window and collapses to a stack on a narrow one, so the width decides, not the device.
- **App**: `AppDependencies` creates the repository and settings; a debug launch argument
  selects the in-memory fake.

### Decisions made during planning

| Decision | Choice | Why |
|----------|--------|-----|
| List state | `RecipeListState`: `.loading`, `.content(RecipeListContent)`, `.failed(RecipesError)` | AGENTS.md: one `state` value. "Empty" is `.content` with no recipes, so the view draws it; a fourth case would duplicate the list. |
| `RecipeListContent` | `recipes` (filtered), `stats` (all recipes), `favoritesOnly`, `refreshError: RecipesError?` | The header shows the cookbook's totals beside the filter switch. A failed refresh over stored recipes shows a banner and keeps the content. |
| First launch, offline | `.failed(.offline)` with a Retry button | The database is empty and the refresh failed; nothing else can be shown. |
| When `.loading` ends | On the first stream emission with recipes, or when the first refresh finishes | A returning launch shows stored recipes at once while the refresh runs behind them. |
| Launch refresh | `.task` refreshes once on appear; pull-to-refresh refreshes again | Download once, read from the database (codelab "Fair use"). |
| Navigation container | `NavigationSplitView(selection:)` from the start | The codelab builds a `NavigationStack` first and swaps it later. Starting with the split view avoids throwaway work; iPhone still shows a stack. |
| Selection | `RecipeListViewModel` owns `selection: RecipeID?` and clears it in the filter event when the filter hides the selected recipe; the detail pane then shows a placeholder | The user never sees a recipe the list no longer shows, and the rule is a plain unit test. No separate navigation model. |
| Detail data | `RecipeDetailViewModel` loads by `RecipeID` with `recipe(id:)`; states `.loading`, `.loaded`, `.notFound` | A selected id can outlive its recipe; `.notFound` is a real state. |
| Form fields | Title, minutes, difficulty, ingredients (one per line) | Matches the codelab brief. The cuisine is fixed to `Other` by the repository. |
| Form errors | A field shows its issue only after the user edited it, or after a failed Save attempt | "Errors appear after the user has typed." |
| Save button | Always enabled. Tapping Save with a failed rule saves nothing, shows every issue, and sets `firstInvalidField` (title, minutes, ingredients order) | Confirmed by the user. A disabled button cannot explain itself or take focus, and the accessibility plan moves focus on a failed Save. This replaces the codelab's "Save cannot be pressed while any rule fails". |
| Keyboards | Number pad for minutes with a keyboard-toolbar Done button | A number pad has no return key. |
| Fake selection | Launch argument `-UITestFake`, honored only under `#if DEBUG` | UI tests need the fake; release builds must not carry the switch. |

### Project facts that shape the code

- `RecipesPresentation` uses `.defaultIsolation(MainActor.self)` (AGENTS.md manifest).
- The app target is `@MainActor` by default; `AppDependencies` needs no `nonisolated`.
- Presentation tests live in `RecipesPresentationTests`, declare `RecipesDomain` as a dependency (the in-memory fake lives there), and mark each suite `@MainActor`, because test targets do not default to it. They run under `swift test` on the Mac.
- Adding a local package to the Xcode project is a one-time GUI step (File > Add Package
  Dependencies > Add Local). Never hand-edit the project file for sources (AGENTS.md).
- Follow the SwiftUI guidance in the `xcode-integration:swiftui-specialist` skill: stable
  `Identifiable` rows in `ForEach`, no inline filtering or sorting in `body`, `@Observable`
  invalidation only through the properties a view reads.

### State matrix for the list screen

| Situation | State | What the user sees |
|-----------|-------|--------------------|
| Launch, store empty, refresh running | `.loading` | Progress indicator |
| Launch, store has recipes | `.content` | Recipes at once; refresh runs behind |
| First launch, offline | `.failed(.offline)` | Error text and Retry |
| Refresh fails, store has recipes | `.content` with `refreshError` | Recipes plus a dismissible banner |
| Filter on, no favourites | `.content`, empty `recipes` | Empty state: "No favourites yet" |
| Store empty after a successful refresh | `.content`, empty `recipes` | Empty state: "No recipes" |

## Technical Considerations

- **Architecture.** Presentation never imports Data. The app imports `RecipesData` to build the
  real repository and settings, and hands them over as protocols.
- **macOS build.** The package declares `.macOS(.v14)` so `swift test` runs on the Mac. iOS-only SwiftUI (`.keyboardType`, `ToolbarItemPlacement.keyboard`, `.navigationBarTitleDisplayMode`, `.topBarTrailing`) sits under `#if os(iOS)`.
- **Performance.** The view model computes the filtered list; views never filter or sort in `body`.
- **Concurrency.** View models are main-actor. The stream consumption runs in a task the view
  owns through `.task`, so it cancels with the view.
- **Security.** User text only reaches the local database; nothing leaves the device.
- **Accessibility.** This plan uses standard controls and system text styles. The next plan
  adds labels, values, announcements, and focus management.

## Implementation Phases

### Phase 1: Presentation target and app wiring

- **Status:** Done
- **Scope:** Add the `RecipesPresentation` target (its test target arrives with Phase 2's first test file, because SwiftPM rejects a test target with no sources), link both local packages into the Xcode project, and build the dependency graph in `AppDependencies` with the one-line fake swap.
- **Files touched:** `Packages/Recipes/Package.swift`, `Packages/Recipes/Sources/RecipesDomain/Repositories/InMemoryRecipeSettings.swift`, `Packages/Recipes/Sources/RecipesPresentation/RecipesRootView.swift`, `Cookbook_ios/App/AppDependencies.swift`, `Cookbook_ios/App/Cookbook_iosApp.swift`, `Cookbook_ios/App/ContentView.swift`, `Cookbook_iosTests/AppDependenciesTests.swift`, `Cookbook_ios.xcodeproj` (package link, done in Xcode)
- **Acceptance criteria:** The app builds with `RecipesPresentation`, `RecipesData`, and `RecipesDomain` linked; `AppDependencies` is the only app file that names `DefaultRecipesRepository`; `-UITestFake` selects the in-memory repository in debug builds.
- **Validation:** `xcodebuild test -project Cookbook_ios.xcodeproj -scheme Cookbook_ios -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' -only-testing:Cookbook_iosTests/AppDependenciesTests -quiet`

### Phase 2: List state and view model

- **Status:** Done
- **Scope:** Create `RecipeListState`, `RecipeListContent`, and `RecipeListViewModel` with the events refresh, toggle favourite, and change filter.
- **Files touched:** `Packages/Recipes/Package.swift`, `Packages/Recipes/Sources/RecipesPresentation/RecipeList/RecipeListState.swift`, `Packages/Recipes/Sources/RecipesPresentation/RecipeList/RecipeListViewModel.swift`, `Packages/Recipes/Tests/RecipesPresentationTests/RecipeListViewModelTests.swift`
- **Acceptance criteria:** Tests with the fake repository cover content after loading, `.failed(.offline)` when the first load fails with nothing stored, the banner when a refresh fails over stored recipes, the filter changing the list, the filter value persisting through `RecipeSettings`, a favourite toggle reaching the repository, and the selection clearing when the filter hides the selected recipe. The view model imports no UI framework.
- **Validation:** `swift test --package-path Packages/Recipes`

### Phase 3: List screen

- **Status:** Done
- **Scope:** Create `RecipeListView` (outer) and `RecipeListContentView` (inner) with the header, the filter switch, rows, pull-to-refresh, Retry, the empty states, and previews. iOS-only modifiers sit under `#if os(iOS)`, so `swift build` works on the Mac.
- **Files touched:** `Packages/Recipes/Sources/RecipesPresentation/RecipeList/RecipeListView.swift`, `Packages/Recipes/Sources/RecipesPresentation/RecipeList/RecipeListContentView.swift`, `Packages/Recipes/Sources/RecipesPresentation/RecipeList/RecipeRowView.swift`
- **Acceptance criteria:** Four previews (loading, content, empty, error) render with the in-memory fake and no database; the header shows total, favourites, and average minutes; a row shows title, cuisine, total minutes, difficulty, and a "Yours" marker for user recipes.
- **Validation:** `swift build --package-path Packages/Recipes && test "$(grep -c '#Preview' Packages/Recipes/Sources/RecipesPresentation/RecipeList/RecipeListContentView.swift)" -ge 4`

### Phase 4: Detail, navigation, and adaptive layout

- **Status:** Done
- **Scope:** Create the detail screen with ingredients and steps, and the root view with `NavigationSplitView` bound to the list view model's selection, with a placeholder for the empty detail pane.
- **Files touched:** `Packages/Recipes/Sources/RecipesPresentation/RecipeDetail/RecipeDetailView.swift`, `Packages/Recipes/Sources/RecipesPresentation/RecipeDetail/RecipeDetailViewModel.swift`, `Packages/Recipes/Sources/RecipesPresentation/RecipesRootView.swift`, `Packages/Recipes/Tests/RecipesPresentationTests/RecipeDetailViewModelTests.swift`
- **Acceptance criteria:** Selecting a recipe opens its detail and Back returns to the same scroll position; the detail view model reports `.notFound` for an unknown id; on an iPad, rotating or resizing the window moves between one and two panes without losing the selected recipe.
- **Validation:** `swift test --package-path Packages/Recipes`

### Phase 5: New-recipe form

- **Status:** Done
- **Scope:** Create the form and its view model: edited-field tracking, Save validating through `RecipeDraft.validation`, `firstInvalidField`, and the number pad with a Done button (under `#if os(iOS)`). Then update `AGENTS.md` for the presentation target and the app wiring (a separate `docs:` commit).
- **Files touched:** `Packages/Recipes/Sources/RecipesPresentation/RecipeForm/RecipeFormView.swift`, `Packages/Recipes/Sources/RecipesPresentation/RecipeForm/RecipeFormViewModel.swift`, `Packages/Recipes/Sources/RecipesPresentation/RecipeList/RecipeListContentView.swift`, `Packages/Recipes/Tests/RecipesPresentationTests/RecipeFormViewModelTests.swift`, `AGENTS.md`
- **Acceptance criteria:** Tapping Save with a failed rule saves nothing, shows every issue, and sets `firstInvalidField`; an issue appears only after its field was edited or Save was attempted; a saved recipe appears in the list marked as the user's and survives a refresh and an app restart; `AGENTS.md` describes the presentation target and the new app wiring.
- **Validation:** `swift test --package-path Packages/Recipes`

## Success Criteria

```success-criteria
GOAL: Cookbook runs end to end: a list with header and favourites filter, a detail screen, a new-recipe form, and a width-adaptive layout, all driven by view models that depend on RecipesDomain only, with the real repository injected by the app and a one-line swap to the fake.

SUCCESS CRITERIA:
- RecipesPresentation depends on RecipesDomain only and defaults to MainActor | verify: swift package --package-path Packages/Recipes dump-package | python3 -I -c 'import json,sys; t={x["name"]:x for x in json.load(sys.stdin)["targets"]}; sys.exit(0 if [(d["byName"] if "byName" in d else d["product"])[0] for d in t["RecipesPresentation"]["dependencies"]]==["RecipesDomain"] else 1)' && grep -q 'defaultIsolation(MainActor.self)' Packages/Recipes/Package.swift
- Presentation code imports neither the data layer nor a networking or persistence framework | verify: ! grep -rEq '^(@testable |public |internal |package )?import (RecipesData|APIClient|SwiftData)' Packages/Recipes/Sources/RecipesPresentation
- View models import no UI framework | verify: ! grep -rEq '^(@testable |public |internal |package )?import (SwiftUI|UIKit)' Packages/Recipes/Sources/RecipesPresentation/RecipeList/RecipeListViewModel.swift Packages/Recipes/Sources/RecipesPresentation/RecipeDetail/RecipeDetailViewModel.swift Packages/Recipes/Sources/RecipesPresentation/RecipeForm/RecipeFormViewModel.swift
- The list view model passes tests for content, first-launch failure, refresh banner, filter, and favourite toggle | verify: swift test list --package-path Packages/Recipes | grep -q RecipeListViewModelTests && swift test --package-path Packages/Recipes --filter RecipeListViewModelTests
- The detail and form view models pass their tests, and Save with a failed rule exposes `firstInvalidField` | verify: swift test list --package-path Packages/Recipes | grep -q RecipeDetailViewModelTests && swift test --package-path Packages/Recipes --filter RecipeDetailViewModelTests && swift test list --package-path Packages/Recipes | grep -q RecipeFormViewModelTests && swift test --package-path Packages/Recipes --filter RecipeFormViewModelTests
- Four list previews (loading, content, empty, error) exist and need no database | verify: test "$(grep -c '#Preview' Packages/Recipes/Sources/RecipesPresentation/RecipeList/RecipeListContentView.swift)" -ge 4
- Replacing the real repository with the fake is a one-line change: only AppDependencies names the real repository, and the fake is selected only in debug builds | verify: test "$(grep -rl 'DefaultRecipesRepository' Cookbook_ios | wc -l | tr -d ' ')" = 1 && grep -q '#if DEBUG' Cookbook_ios/App/AppDependencies.swift
- The app builds and its unit tests pass on the simulator | verify: xcodebuild test -project Cookbook_ios.xcodeproj -scheme Cookbook_ios -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' -only-testing:Cookbook_iosTests -quiet
- First launch, online: the list fills from DummyJSON, the header shows 50 recipes, and a favourite survives a second pull-to-refresh | verify: manual 1. Delete the app from the simulator. 2. Run the app with network on. 3. Confirm the list shows 50 recipes sorted by title and the header reads 50 recipes. 4. Favourite one recipe and pull to refresh. 5. Confirm it is still a favourite.
- Offline: after the first download everything but refresh works, and a first launch offline shows the error with Retry | verify: manual 1. With recipes downloaded, turn network off and relaunch; confirm the list, filter, detail, and form work. 2. Delete the app, relaunch offline; confirm the error and Retry. 3. Turn network on and tap Retry; confirm the list fills.
- Selecting a recipe opens its detail, Back keeps the scroll position, and an iPad switches between one and two panes without losing the selection | verify: manual 1. Scroll the list down and open a recipe. 2. Go back; confirm the same scroll position. 3. On an iPad simulator, select a recipe, rotate, and confirm it stays selected in both layouts. 4. Turn the filter on so it hides the selected recipe; confirm the detail pane shows the placeholder.
- The filter choice survives a relaunch | verify: manual 1. Turn "favourites only" on. 2. Terminate and relaunch the app. 3. Confirm the switch is still on.
- Package tests pass | verify: swift test --package-path Packages/Recipes && swift test --package-path Packages/APIClient

NON-GOALS:
- Accessibility labels, values, announcements, and focus management; the accessibility plan adds them.
- UI tests and the schema migration; the verification plan adds them.
- Editing or deleting user recipes.
- Localization and a String Catalog.
- Image loading beyond a placeholder; recipe photos are out of scope.
- A cuisine or image field in the form.
- Deep links and state restoration.

VERIFICATION COMMAND: swift package --package-path Packages/Recipes dump-package | python3 -I -c 'import json,sys; t={x["name"]:x for x in json.load(sys.stdin)["targets"]}; sys.exit(0 if [(d["byName"] if "byName" in d else d["product"])[0] for d in t["RecipesPresentation"]["dependencies"]]==["RecipesDomain"] else 1)' && grep -q 'defaultIsolation(MainActor.self)' Packages/Recipes/Package.swift && ! grep -rEq '^(@testable |public |internal |package )?import (RecipesData|APIClient|SwiftData)' Packages/Recipes/Sources/RecipesPresentation && ! grep -rEq '^(@testable |public |internal |package )?import (SwiftUI|UIKit)' Packages/Recipes/Sources/RecipesPresentation/RecipeList/RecipeListViewModel.swift Packages/Recipes/Sources/RecipesPresentation/RecipeDetail/RecipeDetailViewModel.swift Packages/Recipes/Sources/RecipesPresentation/RecipeForm/RecipeFormViewModel.swift && test "$(grep -c '#Preview' Packages/Recipes/Sources/RecipesPresentation/RecipeList/RecipeListContentView.swift)" -ge 4 && test "$(grep -rl 'DefaultRecipesRepository' Cookbook_ios | wc -l | tr -d ' ')" = 1 && grep -q '#if DEBUG' Cookbook_ios/App/AppDependencies.swift && swift test --package-path Packages/Recipes && swift test --package-path Packages/APIClient && xcodebuild test -project Cookbook_ios.xcodeproj -scheme Cookbook_ios -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' -only-testing:Cookbook_iosTests -quiet
```

## Success Metrics

- Package tests stay fast: view-model tests run on the Mac with no simulator.
- Every screen has at least one preview that renders without the network or a database.
- The app starts with stored recipes visible before the refresh finishes.

## Dependencies & Risks

| Risk | Mitigation |
|------|------------|
| Linking local packages needs a GUI step that an agent cannot script | Phase 1 lists it as a manual step with its own check: the build must pass. |
| `NavigationSplitView` selection and scroll restoration differ between iPhone and iPad | The manual criteria cover both; the selection rule lives in `RecipeListViewModel` and is unit-tested. |
| Stream consumption leaks or runs twice | The view owns the task through `.task`; the view model test checks that one `start()` yields one subscription. |
| The launch argument ships in release | It sits under `#if DEBUG`, and a criterion greps for it. |
| `@Observable` view model recreated on every view update | The root view owns the view models in `@State`. |
| Plan size: five phases | Each phase builds and passes on its own; `/build` runs one phase per context window. |

Prerequisites: `2026-12-02-feat-recipe-data-layer-plan.md` and
`2026-12-02-feat-recipe-domain-logic-plan.md`, both merged.

## References & Research

- Architecture and conventions: `AGENTS.md` (presentation layer, concurrency, testing)
- Codelab "Practice", phase "Build the presentation layer": `Native Mobile Codelab.html#practice`
- Data layer contract: `docs/plan/2026-12-02-feat-recipe-data-layer-plan.md`
- Domain rules: `docs/plan/2026-12-02-feat-recipe-domain-logic-plan.md`
- SwiftUI guidance: skill `xcode-integration:swiftui-specialist`
