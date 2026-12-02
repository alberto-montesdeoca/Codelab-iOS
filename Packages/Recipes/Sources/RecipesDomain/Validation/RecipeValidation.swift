/// The outcome of validating a ``RecipeDraft``.
public enum RecipeValidation: Equatable, Sendable {
    /// Every rule passes.
    case valid
    /// At least one rule fails; the set holds every failing rule.
    case invalid(Set<RecipeValidationIssue>)
}
