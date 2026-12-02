import Observation
import RecipesDomain

/// Drives the recipe list: loads, refreshes, filters, and favourites recipes.
@Observable
final class RecipeListViewModel {
    /// What the list screen renders.
    private(set) var state: RecipeListState = .loading
    /// The recipe selected in the list, cleared when the filter hides it.
    var selection: RecipeID?

    private enum RefreshOutcome: Equatable {
        case pending
        case succeeded
        case failed(RecipesError)
    }

    private let repository: any RecipesRepository
    private let settings: any RecipeSettings
    private var allRecipes: [Recipe] = []
    private var hasEmission = false
    private var outcome: RefreshOutcome = .pending
    private var favoritesOnly: Bool
    private var hasStarted = false
    private var subscription: Task<Void, Never>?

    /// Creates a view model over `repository`, reading the stored filter from `settings`.
    init(repository: any RecipesRepository, settings: any RecipeSettings) {
        self.repository = repository
        self.settings = settings
        favoritesOnly = settings.isFavoritesOnly
    }

    /// Subscribes to the recipes and refreshes once; later calls do nothing.
    ///
    /// The subscription and the launch refresh outlive the calling task, so leaving the screen
    /// and coming back neither refreshes nor subscribes again.
    func start() async {
        guard !hasStarted else { return }
        hasStarted = true
        let stream = repository.recipes()
        subscription = Task { [weak self] in
            for await recipes in stream {
                guard let self else { return }
                apply(recipes)
            }
        }
        await Task { await refresh() }.value
    }

    /// Downloads the recipes again; a failure becomes a banner, or the failed state when nothing is stored.
    func refresh() async {
        outcome = .pending
        recompute()
        do {
            try await repository.refresh()
            outcome = .succeeded
        } catch {
            outcome = .failed(error as? RecipesError ?? .server)
        }
        recompute()
    }

    /// Turns the favourites filter on or off and saves the choice.
    func setFavoritesOnly(_ isOn: Bool) {
        favoritesOnly = isOn
        settings.isFavoritesOnly = isOn
        if let selection, !visibleRecipes.contains(where: { $0.id == selection }) {
            self.selection = nil
        }
        recompute()
    }

    /// Flips the favourite mark of `recipe`.
    func toggleFavorite(_ recipe: Recipe) async {
        do {
            try await repository.setFavorite(!recipe.isFavorite, for: recipe.id)
        } catch {
            outcome = .failed(error as? RecipesError ?? .storage)
            recompute()
        }
    }

    /// Hides the refresh banner.
    func dismissRefreshError() {
        guard case .failed = outcome else { return }
        outcome = .succeeded
        recompute()
    }

    private var visibleRecipes: [Recipe] {
        favoritesOnly ? allRecipes.filter(\.isFavorite) : allRecipes
    }

    private func apply(_ recipes: [Recipe]) {
        allRecipes = recipes
        hasEmission = true
        recompute()
    }

    private func recompute() {
        if !allRecipes.isEmpty {
            var refreshError: RecipesError?
            if case .failed(let error) = outcome { refreshError = error }
            state = .content(content(refreshError: refreshError))
            return
        }
        switch outcome {
        case .pending:
            state = .loading
        case .succeeded:
            state = hasEmission ? .content(content(refreshError: nil)) : .loading
        case .failed(let error):
            state = .failed(error)
        }
    }

    private func content(refreshError: RecipesError?) -> RecipeListContent {
        RecipeListContent(
            recipes: visibleRecipes,
            stats: CookbookStats(recipes: allRecipes),
            favoritesOnly: favoritesOnly,
            refreshError: refreshError
        )
    }
}
