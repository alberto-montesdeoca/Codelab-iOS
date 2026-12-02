/// The user's persisted recipe preferences.
public protocol RecipeSettings: Sendable {
    /// Whether the recipe list shows only favourites. Defaults to `false`.
    var isFavoritesOnly: Bool { get nonmutating set }
}
