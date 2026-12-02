import RecipesDomain

/// What the recipe list screen shows.
enum RecipeListState: Equatable {
    /// The first load is running and nothing is stored yet.
    case loading
    /// Recipes to show, possibly none, with the header figures and an optional refresh banner.
    case content(RecipeListContent)
    /// The first load failed and nothing is stored, so the screen offers Retry.
    case failed(RecipesError)
}

/// The data behind the list screen once it has something to show.
struct RecipeListContent: Equatable {
    /// The recipes to list, after the favourites filter.
    let recipes: [Recipe]
    /// The header figures, computed from every recipe, not only the filtered ones.
    let stats: CookbookStats
    /// Whether the list shows favourites only.
    let favoritesOnly: Bool
    /// The error of a failed refresh or write over stored recipes, shown as a banner.
    let refreshError: RecipesError?
}
