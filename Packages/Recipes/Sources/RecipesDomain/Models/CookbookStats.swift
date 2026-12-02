/// The figures shown in the cookbook header, computed from the recipes on screen.
public struct CookbookStats: Equatable, Sendable {
    /// How many recipes the cookbook holds.
    public let totalRecipes: Int
    /// How many of them are favourites.
    public let favoriteCount: Int
    /// The mean of the recipes' total minutes, or `0` when there are no recipes.
    public let averageMinutes: Double

    /// Computes the figures for `recipes`.
    public init(recipes: [Recipe]) {
        totalRecipes = recipes.count
        favoriteCount = recipes.count(where: \.isFavorite)
        averageMinutes =
            recipes.isEmpty
            ? 0
            : Double(recipes.reduce(0) { $0 + $1.totalMinutes }) / Double(recipes.count)
    }
}
