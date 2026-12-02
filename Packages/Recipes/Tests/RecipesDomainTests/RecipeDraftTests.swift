import Testing

@testable import RecipesDomain

@Suite
struct RecipeDraftTests {
    @Test
    func aValidDraftIsValid() {
        #expect(makeDraft().validation == .valid)
    }

    @Test(arguments: [
        ValidationCase("empty title", makeDraft(title: ""), .invalid([.titleBlank])),
        ValidationCase("spaces-only title", makeDraft(title: "   "), .invalid([.titleBlank])),
        ValidationCase("newline-only title", makeDraft(title: "\n"), .invalid([.titleBlank])),
        ValidationCase(
            "80-character title",
            makeDraft(title: String(repeating: "a", count: 80)),
            .valid
        ),
        ValidationCase(
            "81-character title",
            makeDraft(title: String(repeating: "a", count: 81)),
            .invalid([.titleTooLong])
        ),
        ValidationCase(
            "80 characters plus surrounding spaces",
            makeDraft(title: "  " + String(repeating: "a", count: 80) + "  "),
            .valid
        ),
        ValidationCase("nil minutes", makeDraft(minutes: nil), .invalid([.minutesOutOfRange])),
        ValidationCase("0 minutes", makeDraft(minutes: 0), .invalid([.minutesOutOfRange])),
        ValidationCase("1 minute", makeDraft(minutes: 1), .valid),
        ValidationCase("600 minutes", makeDraft(minutes: 600), .valid),
        ValidationCase("601 minutes", makeDraft(minutes: 601), .invalid([.minutesOutOfRange])),
        ValidationCase("no ingredients", makeDraft(ingredients: []), .invalid([.noIngredients])),
        ValidationCase(
            "only blank ingredients",
            makeDraft(ingredients: ["", "  "]),
            .invalid([.noIngredients])
        ),
        ValidationCase(
            "only whitespace-control ingredients",
            makeDraft(ingredients: ["\n", "\t"]),
            .invalid([.noIngredients])
        ),
        ValidationCase(
            "one real ingredient among blanks",
            makeDraft(ingredients: ["", "Flour"]),
            .valid
        ),
        ValidationCase("negative minutes", makeDraft(minutes: -1), .invalid([.minutesOutOfRange])),
    ])
    func validationReportsExactlyTheBrokenRules(_ testCase: ValidationCase) {
        #expect(testCase.draft.validation == testCase.expected)
    }

    @Test
    func normalizedTrimsTheTitleAndDropsBlankIngredients() {
        let draft = makeDraft(title: "  Toast \n", ingredients: ["", " Flour ", "  "])

        let normalized = draft.normalized

        #expect(normalized.title == "Toast")
        #expect(normalized.ingredients == ["Flour"])
        #expect(normalized.minutes == draft.minutes)
        #expect(normalized.difficulty == draft.difficulty)
    }

    @Test
    func aBlankTitleWithEveryOtherRuleBrokenReportsThreeIssues() {
        let draft = makeDraft(title: "  ", minutes: nil, ingredients: [])

        #expect(
            draft.validation
                == .invalid([.titleBlank, .minutesOutOfRange, .noIngredients])
        )
    }

    @Test
    func aTooLongTitleWithEveryOtherRuleBrokenReportsThreeIssues() {
        let draft = makeDraft(title: String(repeating: "a", count: 81), minutes: 0, ingredients: [])

        #expect(draft.validation == .invalid([.titleTooLong, .minutesOutOfRange, .noIngredients]))
    }
}

struct ValidationCase: CustomTestStringConvertible, Sendable {
    let label: String
    let draft: RecipeDraft
    let expected: RecipeValidation

    init(_ label: String, _ draft: RecipeDraft, _ expected: RecipeValidation) {
        self.label = label
        self.draft = draft
        self.expected = expected
    }

    var testDescription: String { label }
}

private func makeDraft(
    title: String = "Toast",
    minutes: Int? = 5,
    ingredients: [String] = ["Bread"]
) -> RecipeDraft {
    RecipeDraft(title: title, minutes: minutes, difficulty: .easy, ingredients: ingredients)
}
