---
title: "feat: add recipe accessibility"
type: feat
date: 2026-12-02
---

## feat: add recipe accessibility - Standard

## Overview

Make every Cookbook screen work with VoiceOver, the largest Dynamic Type sizes, and the
minimum touch-target size. The plan labels the favourite button and the rows, marks headings,
announces a saved recipe and a failed refresh, and moves focus to the first invalid form field.

This is plan 4 of 5 that finish the codelab "Practice" section. It starts after
`2026-12-02-feat-recipe-presentation-layer-plan.md` merges.

## Problem Statement / Motivation

The presentation plan ships standard controls and system text styles but no accessibility
semantics: a favourite button reads as an unlabeled icon, a row reads as four separate stops,
and a failed Save gives a screen-reader user no clue which field to fix. Apple's accessibility
nutrition labels (VoiceOver, Dynamic Type, Sufficient Contrast) ask for these behaviors, and the
codelab requires "add a recipe using only the screen reader".

## Proposed Solution

- **Rows and buttons.** The text block of each row combines into one element
  (`.accessibilityElement(children: .combine)`), which reads title, cuisine, minutes, and difficulty in order.
  The favourite button stays its own element with the label `Favourite, <title>`, the value `On` or `Off`, and the toggle trait.
- **Headings and decoration.** Section titles carry the header trait; decorative images hide.
- **Scale.** Text uses system text styles only. At accessibility sizes the row and header lay out
  vertically. `Button` and `Toggle` already meet the 44-point target; the audit in the next plan checks it.
- **Announcements and focus.** `AccessibilityNotification.Announcement` posts when a recipe is
  saved and when a refresh fails. An `AccessibilityFocusState` moves focus to the first invalid
  form field after a failed Save.

### Decisions made during planning

| Decision | Choice | Why |
|----------|--------|-----|
| Row label | `.combine` reads title, cuisine, minutes, and difficulty in visual order; add a custom label only if the VoiceOver check fails | Matches the codelab and adds no type. |
| Favourite button | Label `Favourite, <title>`, value `On` or `Off`, toggle trait | The title makes the label unique per row, for VoiceOver and for the UI tests that find it by label. |
| Dynamic Type | Text styles only; at `dynamicTypeSize.isAccessibilitySize` the row stacks vertically | A fixed-size font or a single-line layout cuts text at the largest size. |
| Announcements | Saved recipe, failed refresh; no announcement for a successful refresh | The codelab names these two events. A silent success matches the visual behavior. |
| Focus order on a failed Save | Title, minutes, ingredients; the first failing field gets focus | The form view model exposes `firstInvalidField`, tested without UI. |
| Number pad | Keyboard-toolbar Done button (from the presentation plan) is labeled | A number pad has no return key. |
| Motion and contrast | System colors only; no custom animation | Reduce Motion and Increase Contrast follow the system. A criterion greps for hard-coded colors. |
| Automation | The `performAccessibilityAudit` check lands in the verification plan | An audit needs the UI-test target and the fake, which that plan builds. |

### Project facts that shape the code

- The `xcode-integration:accessibility-voiceover-specialist` and
  `accessibility-dynamic-type-specialist` skills audit a view against Apple's nutrition labels;
  run both at the end of each phase.
- Accessibility text is English in this plan (localization is a non-goal).
- The views already split into an outer connected view and an inner content view; modifiers go on
  the inner view so previews exercise them.

## Technical Considerations

- **Architecture.** All changes sit in `RecipesPresentation`; no new dependency.
- **Performance.** Combining elements adds no cost; the label function runs once per row render.
- **Testing.** No new logic needs a unit test: `firstInvalidField` is tested in the presentation plan. VoiceOver behavior is verified by
  hand and by the audit in the next plan.

## Implementation Phases

### Phase 1: Describe and structure the UI

- **Status:** Done
- **Scope:** Combine each row into one element, give the favourite button its label and value, mark headings, and hide decorative images.
- **Files touched:** `Packages/Recipes/Sources/RecipesPresentation/RecipeList/RecipeRowView.swift`, `Packages/Recipes/Sources/RecipesPresentation/RecipeList/RecipeListContentView.swift`, `Packages/Recipes/Sources/RecipesPresentation/RecipeDetail/RecipeDetailView.swift`
- **Acceptance criteria:** The favourite button reads `Favourite, <title>` with the value `On` or `Off`; with VoiceOver on, each row's text is one stop that reads title, cuisine, minutes, and difficulty.
- **Validation:** `swift build --package-path Packages/Recipes && grep -rq 'accessibilityElement(children: .combine)' Packages/Recipes/Sources/RecipesPresentation && grep -rq 'isHeader' Packages/Recipes/Sources/RecipesPresentation`

### Phase 2: Scale, announce, and move focus

- **Status:** Not started
- **Scope:** Stack the row at accessibility sizes, post the two announcements, and move focus to `firstInvalidField` (created and tested in the presentation plan) after a failed Save.
- **Files touched:** `Packages/Recipes/Sources/RecipesPresentation/RecipeList/RecipeRowView.swift`, `Packages/Recipes/Sources/RecipesPresentation/RecipeList/RecipeListContentView.swift`, `Packages/Recipes/Sources/RecipesPresentation/RecipeForm/RecipeFormView.swift`, `AGENTS.md`
- **Acceptance criteria:** A failed Save moves focus to the field `firstInvalidField` names; no screen cuts text at the largest size; a recipe can be added with the screen reader alone; `AGENTS.md` notes the accessibility rules.
- **Validation:** `swift test --package-path Packages/Recipes`

## Success Criteria

```success-criteria
GOAL: Every Cookbook screen reads correctly with VoiceOver, stays legible at the largest text size, announces a saved recipe and a failed refresh, and moves focus to the first invalid form field.

SUCCESS CRITERIA:
- The views declare the semantics: combined rows, header traits, a favourite label and value, announcements, and focus state | verify: grep -rq 'accessibilityElement(children: .combine)' Packages/Recipes/Sources/RecipesPresentation && grep -rq 'isHeader' Packages/Recipes/Sources/RecipesPresentation && grep -rq 'accessibilityValue' Packages/Recipes/Sources/RecipesPresentation && grep -rq 'AccessibilityNotification.Announcement(' Packages/Recipes/Sources/RecipesPresentation && grep -rq '.post()' Packages/Recipes/Sources/RecipesPresentation && grep -rq 'AccessibilityFocusState' Packages/Recipes/Sources/RecipesPresentation
- No fixed font size and no hard-coded color in the views | verify: ! grep -rEq '\.font\(\.system\(size|Color\(red:|Color\(#|\.(foregroundColor|foregroundStyle|tint)\(\.(red|blue|green|gray|black|white|orange|yellow|pink|purple)\)|Color\.(red|blue|green|gray|black|white)' Packages/Recipes/Sources/RecipesPresentation
- Package tests pass | verify: swift test --package-path Packages/Recipes
- With VoiceOver on, each list row is one stop, and the favourite button says what it does and whether it is on | verify: manual 1. Run the app on a device or simulator with VoiceOver on. 2. Swipe through the list; confirm each row reads title, cuisine, minutes, and difficulty as one item. 3. move to the favourite button; confirm it reads "Favourite, <recipe title>, On/Off, toggle", then toggle it and confirm the value changes. If the row text reads out of order, add a custom label and note it here. 4. Confirm the screen title and header read as headings.
- No text is cut off at the largest text size on the list, the detail, and the form | verify: manual 1. In Settings > Accessibility > Display & Text Size > Larger Text, set the largest accessibility size. 2. Open the list, a detail, and the form. 3. Confirm all text wraps or scrolls and no text is truncated. 4. Repeat in dark mode with Increase Contrast on.
- A recipe can be added using only the screen reader, with announcements and focus | verify: manual 1. Turn VoiceOver on and close your eyes or use Screen Curtain. 2. Open the form and tap Save with an empty title; confirm VoiceOver moves to the title field. 3. Fill every field and save; confirm VoiceOver announces that the recipe was saved. 4. Turn network off and pull to refresh; confirm VoiceOver announces the failure.

NON-GOALS:
- Automated accessibility audits and UI tests; the verification plan adds them.
- Localization of accessibility strings.
- Custom rotors, custom gestures, or a Voice Control pass.
- Announcing a successful refresh.

VERIFICATION COMMAND: grep -rq 'accessibilityElement(children: .combine)' Packages/Recipes/Sources/RecipesPresentation && grep -rq 'isHeader' Packages/Recipes/Sources/RecipesPresentation && grep -rq 'accessibilityValue' Packages/Recipes/Sources/RecipesPresentation && grep -rq 'AccessibilityNotification.Announcement(' Packages/Recipes/Sources/RecipesPresentation && grep -rq '.post()' Packages/Recipes/Sources/RecipesPresentation && grep -rq 'AccessibilityFocusState' Packages/Recipes/Sources/RecipesPresentation && ! grep -rEq '\.font\(\.system\(size|Color\(red:|Color\(#|\.(foregroundColor|foregroundStyle|tint)\(\.(red|blue|green|gray|black|white|orange|yellow|pink|purple)\)|Color\.(red|blue|green|gray|black|white)' Packages/Recipes/Sources/RecipesPresentation && swift test --package-path Packages/Recipes
```

## Success Metrics

- Zero "Dynamic Type font size is partially unsupported" issues in the Accessibility Inspector audit of the list and the form.
- A first-time user completes "add a recipe" with VoiceOver on, without sight of the screen.

## Dependencies & Risks

| Risk | Mitigation |
|------|------------|
| A combined row hides the favourite button from VoiceOver | The button stays reachable as an accessibility action; the manual criterion checks it. |
| An announcement posts before the screen settles and VoiceOver drops it | Post after the state change, on the main actor; check by hand on a device. |
| Focus moves to a field that is off screen | `AccessibilityFocusState` scrolls it into view inside a `Form`; the manual criterion covers the ingredients field. |
| Manual criteria rot | The verification plan adds `performAccessibilityAudit` so part of this is automated. |

Prerequisite: `2026-12-02-feat-recipe-presentation-layer-plan.md`, merged.

## References & Research

- Architecture and conventions: `AGENTS.md`
- Codelab "Practice", phase "Make it accessible": `Native Mobile Codelab.html#practice`
- Skills: `xcode-integration:accessibility-voiceover-specialist`, `xcode-integration:accessibility-dynamic-type-specialist`, `xcode-integration:accessibility-sufficient-contrast-specialist`
- Apple: Accessibility nutrition labels, `AccessibilityNotification`, `AccessibilityFocusState`
