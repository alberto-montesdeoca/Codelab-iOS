import RecipesDomain
import Testing

@testable import RecipesPresentation

/// A repository whose lookups always throw.
private struct ThrowingRecipesRepository: RecipesRepository {
    func recipes() -> AsyncStream<[Recipe]> { AsyncStream { $0.finish() } }
    func recipe(id: RecipeID) async throws -> Recipe? { throw RecipesError.storage }
    func refresh() async throws {}
    func setFavorite(_ isFavorite: Bool, for id: RecipeID) async throws {}
    func add(_ draft: RecipeDraft) async throws -> Recipe { throw RecipesError.storage }
}

@MainActor
@Suite("RecipeDetailViewModel")
struct RecipeDetailViewModelTests {
    private let known = RecipeSamples.all[0]

    @Test("starts in the loading state")
    func startsLoading() {
        let viewModel = RecipeDetailViewModel(
            id: known.id,
            repository: InMemoryRecipesRepository(recipes: [known])
        )
        #expect(viewModel.state == .loading)
    }

    @Test("loads the recipe for a known id")
    func loadsKnownRecipe() async {
        let viewModel = RecipeDetailViewModel(
            id: known.id,
            repository: InMemoryRecipesRepository(recipes: [known])
        )
        await viewModel.load()
        #expect(viewModel.state == .loaded(known))
    }

    @Test("reports notFound for an unknown id")
    func reportsNotFound() async {
        let viewModel = RecipeDetailViewModel(
            id: RecipeID(rawValue: 987_654),
            repository: InMemoryRecipesRepository(recipes: [known])
        )
        await viewModel.load()
        #expect(viewModel.state == .notFound)
    }

    @Test("reports notFound when the lookup fails")
    func reportsNotFoundOnFailure() async {
        let viewModel = RecipeDetailViewModel(id: known.id, repository: ThrowingRecipesRepository())
        await viewModel.load()
        #expect(viewModel.state == .notFound)
    }
}
