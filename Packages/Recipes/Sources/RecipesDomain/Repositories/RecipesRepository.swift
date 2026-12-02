/// The app's single source of recipes: reads, refreshes from the server, and user changes.
public protocol RecipesRepository: Sendable {
    /// The recipes sorted by title; emits the current list, then again after every write.
    func recipes() -> AsyncStream<[Recipe]>
    /// One recipe, or `nil` when the id is unknown.
    func recipe(id: RecipeID) async throws -> Recipe?
    /// Downloads every page and saves them once; throws a `RecipesError`. Stored recipes stay readable on failure.
    func refresh() async throws
    /// Marks the recipe as a favourite or not.
    func setFavorite(_ isFavorite: Bool, for id: RecipeID) async throws
    /// Inserts a user recipe with the next negative id and the cuisine `Other`.
    ///
    /// Throws `RecipesError.invalidDraft` when the draft fails validation.
    func add(_ draft: RecipeDraft) async throws -> Recipe
}
