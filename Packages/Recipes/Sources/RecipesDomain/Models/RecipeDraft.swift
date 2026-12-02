/// The fields a user fills in to create a recipe, before any validation.
public struct RecipeDraft: Hashable, Sendable {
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
}
