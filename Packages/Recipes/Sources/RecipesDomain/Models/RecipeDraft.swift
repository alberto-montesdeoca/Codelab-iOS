import Foundation

/// The fields a user fills in to create a recipe, before any validation.
public struct RecipeDraft: Hashable, Sendable {
    private static let maxTitleLength = 80
    private static let minutesRange = 1...600

    /// The recipe's title as typed.
    public var title: String
    /// The total time in minutes, or `nil` when the field is empty.
    public var minutes: Int?
    /// How hard the recipe is.
    public var difficulty: Difficulty
    /// The ingredients as typed, one per entry.
    public var ingredients: [String]

    /// Creates a draft from its fields.
    public init(title: String, minutes: Int?, difficulty: Difficulty, ingredients: [String]) {
        self.title = title
        self.minutes = minutes
        self.difficulty = difficulty
        self.ingredients = ingredients
    }

    /// Checks the draft against every rule and reports each one it breaks.
    ///
    /// The title and ingredients are trimmed of whitespace and newlines first. The title must
    /// not be blank and has at most 80 characters, the minutes must be 1 to 600, and at least
    /// one ingredient must have text.
    public var validation: RecipeValidation {
        var issues: Set<RecipeValidationIssue> = []

        let trimmedTitle = title.trimmed
        if trimmedTitle.isEmpty {
            issues.insert(.titleBlank)
        } else if trimmedTitle.count > Self.maxTitleLength {
            issues.insert(.titleTooLong)
        }

        let minutesInRange = minutes.map { Self.minutesRange.contains($0) } == true
        if !minutesInRange {
            issues.insert(.minutesOutOfRange)
        }

        let hasIngredient = ingredients.contains { !$0.trimmed.isEmpty }
        if !hasIngredient {
            issues.insert(.noIngredients)
        }

        return issues.isEmpty ? .valid : .invalid(issues)
    }

    /// The draft as it is stored: the title trimmed and the blank ingredients dropped.
    ///
    /// Ingredients are trimmed too. Validation judges the trimmed values, so repositories save these.
    public var normalized: RecipeDraft {
        RecipeDraft(
            title: title.trimmed,
            minutes: minutes,
            difficulty: difficulty,
            ingredients: ingredients.map(\.trimmed).filter { !$0.isEmpty }
        )
    }
}

extension String {
    fileprivate var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
