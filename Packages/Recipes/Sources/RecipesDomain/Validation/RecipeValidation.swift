/// One rule a ``RecipeDraft`` can break.
public enum RecipeValidationIssue: Hashable, Sendable {
    /// The title is empty or only whitespace.
    case titleBlank
    /// The trimmed title is longer than 80 characters.
    case titleTooLong
    /// The minutes are missing, or outside 1 to 600.
    case minutesOutOfRange
    /// No ingredient has any text.
    case noIngredients
}

/// The outcome of validating a ``RecipeDraft``.
public enum RecipeValidation: Equatable, Sendable {
    /// Every rule passes.
    case valid
    /// At least one rule fails; the set holds every failing rule.
    case invalid(Set<RecipeValidationIssue>)
}
