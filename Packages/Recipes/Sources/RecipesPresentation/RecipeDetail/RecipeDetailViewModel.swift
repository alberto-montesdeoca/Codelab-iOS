import Observation
import RecipesDomain

/// What the recipe detail screen shows.
enum RecipeDetailState: Equatable {
    /// The recipe is being looked up.
    case loading
    /// The recipe to show.
    case loaded(Recipe)
    /// The id matches no stored recipe.
    case notFound
    /// The lookup failed, so the screen offers Retry.
    case failed(RecipesError)
}

/// Loads one recipe by id for the detail screen.
@Observable
final class RecipeDetailViewModel {
    /// What the detail screen renders.
    private(set) var state: RecipeDetailState = .loading

    private let id: RecipeID
    private let repository: any RecipesRepository

    /// Creates a view model that shows the recipe with `id` from `repository`.
    init(id: RecipeID, repository: any RecipesRepository) {
        self.id = id
        self.repository = repository
    }

    /// Looks the recipe up and updates `state`.
    func load() async {
        do {
            if let recipe = try await repository.recipe(id: id) {
                state = .loaded(recipe)
            } else {
                state = .notFound
            }
        } catch {
            state = .failed(error as? RecipesError ?? .storage)
        }
    }

    /// Shows the loading state again and repeats the lookup.
    func retry() async {
        state = .loading
        await load()
    }
}
