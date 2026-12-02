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
