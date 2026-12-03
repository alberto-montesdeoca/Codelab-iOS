---
title: "feat: add recipe verification"
type: feat
date: 2026-12-02
---

## feat: add recipe verification - Standard

## Overview

Close the codelab: automate one user journey with a UI test and an accessibility audit, ship a
schema change that adds an optional `notes` field and migrates a real on-disk v1 store, and
review the whole project against `AGENTS.md`.

This is plan 5 of 5 that finish the codelab "Practice" section. It starts after
`2026-12-02-feat-recipe-accessibility-plan.md` merges.

## Problem Statement / Motivation

Until now the checks are unit tests and manual steps. Nothing proves the journey works in the
real app, nothing guards the accessibility work, and nothing proves a released database
survives an upgrade. The codelab's last phase asks for exactly these three.

## Proposed Solution

- **UI tests.** `Cookbook_iosUITests` launches the app with `-UITestFake`, then marks a recipe as
  favourite, turns the filter on, and opens the detail. A second test runs
  `performAccessibilityAudit` on the list. Elements are found by text or accessibility label.
- **Schema change.** Add `RecipesSchemaV2` with `notes: String?` on `RecipeEntity` and a
  `RecipesMigrationPlan` with one lightweight stage. `Recipe` gains `notes: String?`; the detail
  screen shows it when present.
- **Final review.** Run the review agents and the `AGENTS.md` search list, then fix what they find.

### Decisions made during planning

| Decision | Choice | Why |
|----------|--------|-----|
| Test data | The in-memory fake, seeded with a fixed set of recipes, selected by `-UITestFake` | The tests need no network and no database, and results do not depend on the server. |
| Settings in UI tests | The fake setup also uses `InMemoryRecipeSettings` | `UserDefaults` would leak the filter state between runs. |
| Element lookup | By visible text or accessibility label | The codelab bans test-only identifiers; the audit also fails on unlabeled elements. |
| Audit scope | `performAccessibilityAudit` on the list screen, default audit types | The codelab asks for "an accessibility check on the list". |
| Migration style | `MigrationStage.lightweight(fromVersion: RecipesSchemaV1.self, toVersion: RecipesSchemaV2.self)` | Adding an optional attribute needs no custom code. |
| Migration test | An on-disk store in a temporary directory: create it with the v1 schema, save a favourite and a user recipe, close it, reopen it with the v2 schema and the plan | An in-memory store never runs a migration, so it proves nothing. |
| Default for `notes` | `nil` on every migrated row | Existing recipes have no notes. |
| Who writes `notes` | Nothing in the app; tests, previews, and the fake seed it | The codelab only asks to add and show the field. Editing recipes is a non-goal. |
| Review | `/vgv-wingspan:review` for architecture, tests, and simplicity, plus the grep list below | One consolidated report, then fixes in this plan. |

### Project facts that shape the code

- The data plan defines the v1 schema as `RecipesSchemaV1: VersionedSchema` from the start, so v1
  is already frozen when this plan adds v2.
- UI tests run on the simulator: `xcodebuild test -only-testing:Cookbook_iosUITests`.
- The migration test runs under `swift test` on the Mac. If SwiftData cannot open the on-disk v1
  store there, move the test to `Cookbook_iosTests` and record the reason in the phase.

## Technical Considerations

- **Schema versions.** Keep `RecipesSchemaV1` untouched; copy-on-write the entities into V2 and
  point the current typealiases at V2.
- **Domain.** `Recipe.notes` is the last initializer parameter, defaulted to `nil`, so existing
  tests and call sites compile unchanged.
- **UI tests.** One launch per test; the fake resets with each launch.
- **Security.** The launch argument stays under `#if DEBUG` (presentation plan).

## Implementation Phases

### Phase 1: UI tests

- **Status:** Done
- **Scope:** Add the favourite-filter-detail journey and the list accessibility audit to `Cookbook_iosUITests`, using the fake repository.
- **Files touched:** `Cookbook_iosUITests/CookbookJourneyUITests.swift`, `Cookbook_iosUITests/CookbookAccessibilityUITests.swift`, `Packages/Recipes/Sources/RecipesDomain/Repositories/InMemoryRecipesRepository.swift`
- **Acceptance criteria:** The journey test favourites a recipe through its `Favourite, <title>` button, turns the filter on, sees only that recipe, and opens its detail; the audit test finds no issue on the list; no test uses an accessibility identifier. The fake never touches the network, so the tests need none.
- **Validation:** `xcodebuild test -project Cookbook_ios.xcodeproj -scheme Cookbook_ios -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' -only-testing:Cookbook_iosUITests -quiet`

### Phase 2: Schema change

- **Status:** Done
- **Scope:** Add `RecipesSchemaV2` with `notes`, the migration plan, the container factory that now passes `migrationPlan:` (and `CurrentSchema` repointed to V2), `Recipe.notes`, the mapper and entity conversion, and the detail screen's notes section.
- **Files touched:** `Packages/Recipes/Sources/RecipesData/Persistence/RecipesSchemaV2.swift`, `Packages/Recipes/Sources/RecipesData/Persistence/RecipesMigrationPlan.swift`, `Packages/Recipes/Sources/RecipesData/Persistence/RecipesContainer.swift`, `Packages/Recipes/Sources/RecipesData/Persistence/RecipeEntityMapper.swift`, `Packages/Recipes/Sources/RecipesDomain/Models/Recipe.swift`, `Packages/Recipes/Sources/RecipesPresentation/RecipeDetail/RecipeDetailView.swift`, `Packages/Recipes/Tests/RecipesDataTests/RecipesMigrationTests.swift`
- **Acceptance criteria:** A store created with the v1 schema, holding one favourite and one user recipe, opens with v2 and the plan; both recipes are intact and `notes` is `nil`; a recipe saved with notes in v2 reads them back; the detail screen shows notes only when present.
- **Validation:** `swift test --package-path Packages/Recipes`

### Phase 3: Final review

- **Status:** Done
- **Scope:** Review the project against `AGENTS.md`, fix every finding, and bring the docs up to date.
- **Files touched:** `AGENTS.md`, `README.md`, any file a finding names
- **Acceptance criteria:** The grep list returns nothing; every layer has at least one passing test; the review report has no open Critical or Important finding; the manual checks pass.
- **Validation:** `! grep -rEn '\btry!|\bas!|Task\.detached|ObservableObject|\.font\(\.system\(size' Packages/APIClient/Sources Packages/Recipes/Sources Cookbook_ios && swift test --package-path Packages/APIClient && swift test --package-path Packages/Recipes`

## Success Criteria

```success-criteria
GOAL: One automated journey and an accessibility audit protect Cookbook's main flow, a released v1 database upgrades to v2 with its favourite and user recipe intact, and the whole project passes a review against AGENTS.md.

SUCCESS CRITERIA:
- The journey test (favourite, filter, open detail) and the list accessibility audit pass on the simulator | verify: xcodebuild test -project Cookbook_ios.xcodeproj -scheme Cookbook_ios -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' -only-testing:Cookbook_iosUITests -quiet
- UI tests find elements by text or label, not by a test-only identifier | verify: ! grep -rq 'accessibilityIdentifier' Cookbook_iosUITests Cookbook_ios Packages/Recipes/Sources
- The container factory passes the migration plan | verify: grep -q 'migrationPlan:' Packages/Recipes/Sources/RecipesData/Persistence/RecipesContainer.swift
- A v1 on-disk database with a favourite and a user recipe opens in v2 with both intact and `notes` equal to nil | verify: swift test list --package-path Packages/Recipes | grep -q RecipesMigrationTests && swift test --package-path Packages/Recipes --filter RecipesMigrationTests
- The v2 schema declares the migration plan and the optional field | verify: grep -q 'MigrationStage.lightweight' Packages/Recipes/Sources/RecipesData/Persistence/RecipesMigrationPlan.swift && grep -q 'var notes: String?' Packages/Recipes/Sources/RecipesData/Persistence/RecipesSchemaV2.swift
- The detail screen shows notes only when present | verify: manual 1. Run the app with -UITestFake. 2. Open a recipe seeded with notes; confirm the notes section appears. 3. Open one without notes; confirm no notes section appears.
- The review search list returns nothing: force unwraps, forced casts, detached tasks, ObservableObject, fixed font sizes | verify: ! grep -rEn '\btry!|\bas!|Task\.detached|ObservableObject|\.font\(\.system\(size' Packages/APIClient/Sources Packages/Recipes/Sources Cookbook_ios
- Every layer has at least one test and all pass | verify: swift test --package-path Packages/APIClient && swift test --package-path Packages/Recipes && xcodebuild test -project Cookbook_ios.xcodeproj -scheme Cookbook_ios -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' -only-testing:Cookbook_iosTests -quiet
- The UI reads from one source of truth, and the app works in airplane mode | verify: manual 1. Run the app once online so it downloads recipes. 2. Turn on airplane mode and relaunch. 3. Confirm the list, filter, detail, favourite toggle, and new-recipe form work, and only refresh reports an error.
- Dark mode renders every screen legibly | verify: manual 1. Switch to dark mode. 2. Open the list, the detail, and the form. 3. Confirm text and controls keep legible contrast.
- The review report has no open Critical or Important finding | verify: manual 1. Run /vgv-wingspan:review on the branch. 2. Fix each Critical and Important finding. 3. Run it again and confirm none remain.

NON-GOALS:
- Snapshot tests and performance tests.
- Editing recipes or any UI that writes `notes`.
- A CI workflow; the repository has none yet.
- Migrating from v2 to a later version.
- Testing against the live DummyJSON server.

VERIFICATION COMMAND: grep -q 'MigrationStage.lightweight' Packages/Recipes/Sources/RecipesData/Persistence/RecipesMigrationPlan.swift && grep -q 'var notes: String?' Packages/Recipes/Sources/RecipesData/Persistence/RecipesSchemaV2.swift && ! grep -rq 'accessibilityIdentifier' Cookbook_iosUITests Cookbook_ios Packages/Recipes/Sources && ! grep -rEn '\btry!|\bas!|Task\.detached|ObservableObject|\.font\(\.system\(size' Packages/APIClient/Sources Packages/Recipes/Sources Cookbook_ios && swift test --package-path Packages/APIClient && swift test --package-path Packages/Recipes && xcodebuild test -project Cookbook_ios.xcodeproj -scheme Cookbook_ios -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' -quiet
```

## Success Metrics

- The full suite (two package suites, app unit tests, UI tests) passes from one clean checkout.
- A migrated store keeps 100 percent of the recipes it held before the upgrade.

## Dependencies & Risks

| Risk | Mitigation |
|------|------------|
| The app opens its store without the migration plan | Every store goes through `makeRecipesContainer` (data plan, Phase 4); a criterion greps that `migrationPlan:` appears there. |
| `swift test` cannot open an on-disk versioned store | Move `RecipesMigrationTests` to `Cookbook_iosTests` and say so in the phase; the criterion's command changes to the `xcodebuild` form. |
| The lightweight stage does not cover the change | Add a custom stage; the test already checks the result. |
| UI tests flake on first launch | Wait on elements with `waitForExistence`; no fixed sleeps. |
| `performAccessibilityAudit` reports issues from earlier plans | Fix them here; they are real accessibility bugs. |
| The "Final review" phase is open-ended | Its exit is a closed list: the grep list is empty and the review report shows no Critical or Important finding. |

Prerequisite: `2026-12-02-feat-recipe-accessibility-plan.md`, merged.

## References & Research

- Architecture and conventions: `AGENTS.md`
- Codelab "Practice", phase "Verify and review": `Native Mobile Codelab.html#practice`
- Schema v1: `docs/plan/2026-12-02-feat-recipe-data-layer-plan.md`
- Skills: `xcode-integration:modernize-tests`, `vgv-wingspan:review`
