import Foundation

/// A recipe as the app uses it, independent of any API's wire format.
public struct Recipe: Identifiable, Hashable, Sendable {
    /// The recipe's identifier.
    public let id: RecipeID
    /// The recipe's name, shown as its title.
    public let title: String
    /// The cuisine the recipe belongs to.
    public let cuisine: Cuisine
    /// Preparation and cooking time together, in minutes.
    public let totalMinutes: Int
    /// How hard the recipe is, or `nil` when the difficulty is unknown.
    public let difficulty: Difficulty?
    /// The ingredients, in the order the recipe lists them.
    public let ingredients: [String]
    /// The cooking steps, in order.
    public let steps: [String]
    /// The URL of the recipe's photo, or `nil` when there is none.
    public let imageURL: URL?
    /// How many people the recipe serves, or `nil` when unknown.
    public let servings: Int?
    /// The recipe's average rating, or `nil` when it has none.
    public let rating: Double?
    /// Whether the user marked the recipe as a favourite.
    public let isFavorite: Bool
    /// Whether the user created the recipe, as opposed to downloading it.
    public let isUserCreated: Bool
    /// The user's own notes on the recipe, or `nil` when there are none.
    public let notes: String?

    /// Creates a recipe from its fields.
    public init(
        id: RecipeID,
        title: String,
        cuisine: Cuisine,
        totalMinutes: Int,
        difficulty: Difficulty?,
        ingredients: [String],
        steps: [String],
        imageURL: URL?,
        servings: Int?,
        rating: Double?,
        isFavorite: Bool = false,
        isUserCreated: Bool = false,
        notes: String? = nil
    ) {
        self.id = id
        self.title = title
        self.cuisine = cuisine
        self.totalMinutes = totalMinutes
        self.difficulty = difficulty
        self.ingredients = ingredients
        self.steps = steps
        self.imageURL = imageURL
        self.servings = servings
        self.rating = rating
        self.isFavorite = isFavorite
        self.isUserCreated = isUserCreated
        self.notes = notes
    }
}
