import RecipesDomain
import Testing

@testable import RecipesPresentation

private struct UnrelatedError: Error {}

/// A repository whose lookups always throw `error`.
private struct ThrowingRecipesRepository: RecipesRepository {
    var error: any Error = RecipesError.storage
    func recipes() -> AsyncStream<[Recipe]> { AsyncStream { $0.finish() } }
    func recipe(id: RecipeID) async throws -> Recipe? { throw error }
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

    @Test("a failing lookup reports the domain error",
          arguments: [
            (RecipesError.storage as any Error, RecipesError.storage),
            (RecipesError.offline as any Error, RecipesError.offline),
            (UnrelatedError() as any Error, RecipesError.storage),
          ])
    func reportsFailure(thrown: any Error, expected: RecipesError) async {
        let viewModel = RecipeDetailViewModel(
            id: known.id, repository: ThrowingRecipesRepository(error: thrown))
        await viewModel.load()
        #expect(viewModel.state == .failed(expected))
    }

    @Test("retry loads the recipe after a failure")
    func retrySucceeds() async {
        let repository = FlakyRecipesRepository(recipe: known)
        let viewModel = RecipeDetailViewModel(id: known.id, repository: repository)
        await viewModel.load()
        #expect(viewModel.state == .failed(.storage))

        await viewModel.retry()
        #expect(viewModel.state == .loaded(known))
    }
}

/// A repository whose first lookup throws and later ones succeed.
private actor FlakyRecipesRepository: RecipesRepository {
    private let recipe: Recipe
    private var lookups = 0

    init(recipe: Recipe) { self.recipe = recipe }

    nonisolated func recipes() -> AsyncStream<[Recipe]> { AsyncStream { $0.finish() } }
    func recipe(id: RecipeID) async throws -> Recipe? {
        lookups += 1
        if lookups == 1 { throw RecipesError.storage }
        return recipe
    }
    func refresh() async throws {}
    func setFavorite(_ isFavorite: Bool, for id: RecipeID) async throws {}
    func add(_ draft: RecipeDraft) async throws -> Recipe { recipe }
}
