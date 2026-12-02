import RecipesDomain
import Testing

@testable import RecipesPresentation

/// A repository whose `add` always throws the given error.
private struct FailingAddRepository: RecipesRepository {
    let error: RecipesError
    func recipes() -> AsyncStream<[Recipe]> { AsyncStream { $0.finish() } }
    func recipe(id: RecipeID) async throws -> Recipe? { nil }
    func refresh() async throws {}
    func setFavorite(_ isFavorite: Bool, for id: RecipeID) async throws {}
    func add(_ draft: RecipeDraft) async throws -> Recipe { throw error }
}

@MainActor
@Suite("RecipeFormViewModel")
struct RecipeFormViewModelTests {
    private func makeViewModel(
        repository: any RecipesRepository = InMemoryRecipesRepository(recipes: [])
    ) -> RecipeFormViewModel {
        RecipeFormViewModel(repository: repository)
    }

    private func fill(_ viewModel: RecipeFormViewModel) {
        viewModel.title = "Pancakes"
        viewModel.minutesText = "20"
        viewModel.ingredientsText = "Flour\nEggs"
    }

    @Test("starts empty with no issues shown and no field to focus")
    func startsClean() {
        let viewModel = makeViewModel()
        #expect(viewModel.title.isEmpty)
        #expect(viewModel.difficulty == .easy)
        #expect(viewModel.issues(for: .title).isEmpty)
        #expect(viewModel.issues(for: .minutes).isEmpty)
        #expect(viewModel.issues(for: .ingredients).isEmpty)
        #expect(viewModel.firstInvalidField == nil)
        #expect(viewModel.savedRecipe == nil)
    }

    @Test("an issue shows only after its field was edited")
    func issueAfterEdit() {
        let viewModel = makeViewModel()
        viewModel.title = "   "
        #expect(viewModel.issues(for: .title) == [.titleBlank])
        #expect(viewModel.issues(for: .minutes).isEmpty)
        #expect(viewModel.issues(for: .ingredients).isEmpty)
    }

    @Test("a valid edit shows no issue")
    func validEditShowsNothing() {
        let viewModel = makeViewModel()
        viewModel.title = "Soup"
        #expect(viewModel.issues(for: .title).isEmpty)
    }

    @Test("minutes text that is not a number is out of range")
    func nonNumericMinutes() {
        let viewModel = makeViewModel()
        viewModel.minutesText = "abc"
        #expect(viewModel.issues(for: .minutes) == [.minutesOutOfRange])
        viewModel.minutesText = "601"
        #expect(viewModel.issues(for: .minutes) == [.minutesOutOfRange])
        viewModel.minutesText = "30"
        #expect(viewModel.issues(for: .minutes).isEmpty)
    }

    @Test("a failed save shows every issue and saves nothing")
    func failedSaveShowsEverything() async {
        let repository = InMemoryRecipesRepository(recipes: [])
        let viewModel = makeViewModel(repository: repository)
        await viewModel.save()
        #expect(viewModel.issues(for: .title) == [.titleBlank])
        #expect(viewModel.issues(for: .minutes) == [.minutesOutOfRange])
        #expect(viewModel.issues(for: .ingredients) == [.noIngredients])
        #expect(viewModel.savedRecipe == nil)
        var iterator = repository.recipes().makeAsyncIterator()
        #expect(await iterator.next() == [])
    }

    @Test("firstInvalidField follows the order title, minutes, ingredients")
    func firstInvalidFieldOrder() async {
        let viewModel = makeViewModel()
        await viewModel.save()
        #expect(viewModel.firstInvalidField == .title)

        viewModel.title = "Soup"
        await viewModel.save()
        #expect(viewModel.firstInvalidField == .minutes)

        viewModel.minutesText = "10"
        await viewModel.save()
        #expect(viewModel.firstInvalidField == .ingredients)
    }

    @Test("a valid save stores the recipe as the user's and reports it")
    func validSave() async throws {
        let repository = InMemoryRecipesRepository(recipes: [])
        let viewModel = makeViewModel(repository: repository)
        fill(viewModel)
        viewModel.difficulty = .hard
        await viewModel.save()

        let saved = try #require(viewModel.savedRecipe)
        #expect(saved.title == "Pancakes")
        #expect(saved.totalMinutes == 20)
        #expect(saved.difficulty == .hard)
        #expect(saved.ingredients == ["Flour", "Eggs"])
        #expect(saved.isUserCreated)
        #expect(viewModel.firstInvalidField == nil)
        #expect(try await repository.recipe(id: saved.id) == saved)
    }

    @Test("blank ingredient lines are ignored")
    func blankLinesIgnored() async throws {
        let viewModel = makeViewModel()
        viewModel.title = "Toast"
        viewModel.minutesText = "5"
        viewModel.ingredientsText = "Bread\n\n  \nButter\n"
        await viewModel.save()
        let saved = try #require(viewModel.savedRecipe)
        #expect(saved.ingredients == ["Bread", "Butter"])
    }

    @Test("a repository failure is exposed and nothing is reported saved")
    func repositoryFailure() async {
        let viewModel = makeViewModel(repository: FailingAddRepository(error: .storage))
        fill(viewModel)
        await viewModel.save()
        #expect(viewModel.saveError == .storage)
        #expect(viewModel.savedRecipe == nil)
    }
}
