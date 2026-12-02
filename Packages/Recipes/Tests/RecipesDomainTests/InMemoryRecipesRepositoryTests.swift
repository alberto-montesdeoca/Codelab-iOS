import Testing

@testable import RecipesDomain

@Suite
struct InMemoryRecipesRepositoryTests {
    private func makeRecipe(id: Int, title: String) -> Recipe {
        Recipe(
            id: RecipeID(rawValue: id),
            title: title,
            cuisine: Cuisine(name: "Italian"),
            totalMinutes: 10,
            difficulty: .easy,
            ingredients: [],
            steps: [],
            imageURL: nil,
            servings: nil,
            rating: nil
        )
    }

    @Test
    func streamEmitsTheRecipesSortedByTitle() async {
        let repository = InMemoryRecipesRepository(recipes: [
            makeRecipe(id: 1, title: "Pizza"), makeRecipe(id: 2, title: "Aioli"),
        ])

        var iterator = repository.recipes().makeAsyncIterator()
        let first = await iterator.next()

        #expect(first?.map(\.title) == ["Aioli", "Pizza"])
    }

    @Test
    func streamEmitsAgainAfterEveryWrite() async throws {
        let repository = InMemoryRecipesRepository(recipes: [makeRecipe(id: 1, title: "Pizza")])
        var iterator = repository.recipes().makeAsyncIterator()
        _ = await iterator.next()

        try await repository.setFavorite(true, for: RecipeID(rawValue: 1))
        let afterFavorite = await iterator.next()
        _ = try await repository.add(
            RecipeDraft(title: "Aioli", minutes: 5, difficulty: .easy, ingredients: ["Garlic"])
        )
        let afterAdd = await iterator.next()

        #expect(afterFavorite?.map(\.isFavorite) == [true])
        #expect(afterAdd?.map(\.title) == ["Aioli", "Pizza"])
    }

    @Test
    func recipeReturnsTheMatchOrNil() async throws {
        let repository = InMemoryRecipesRepository(recipes: [makeRecipe(id: 1, title: "Pizza")])

        let found = try await repository.recipe(id: RecipeID(rawValue: 1))
        let missing = try await repository.recipe(id: RecipeID(rawValue: 99))

        #expect(found?.title == "Pizza")
        #expect(missing == nil)
    }

    @Test
    func addUsesTheNextNegativeIDAndTheOtherCuisine() async throws {
        let repository = InMemoryRecipesRepository(recipes: [makeRecipe(id: 1, title: "Pizza")])
        let draft = RecipeDraft(title: "Toast", minutes: 5, difficulty: .medium, ingredients: ["Bread"])

        let first = try await repository.add(draft)
        let second = try await repository.add(draft)

        #expect(first.id == RecipeID(rawValue: -1))
        #expect(second.id == RecipeID(rawValue: -2))
        #expect(first.cuisine == Cuisine(name: "Other"))
        #expect(first.isUserCreated)
        #expect(first.totalMinutes == 5)
        #expect(first.difficulty == .medium)
        #expect(first.ingredients == ["Bread"])
    }

    @Test
    func addStoresTheTrimmedTitleAndNonBlankIngredients() async throws {
        let repository = InMemoryRecipesRepository(recipes: [])
        let draft = RecipeDraft(
            title: "  Toast  ",
            minutes: 5,
            difficulty: .easy,
            ingredients: ["", "Flour"]
        )

        let added = try await repository.add(draft)

        #expect(added.title == "Toast")
        #expect(added.ingredients == ["Flour"])
    }

    @Test
    func rejectsInvalidDraft() async throws {
        let repository = InMemoryRecipesRepository(recipes: [makeRecipe(id: 1, title: "Pizza")])
        let draft = RecipeDraft(title: "  ", minutes: 5, difficulty: .easy, ingredients: ["Bread"])

        let error = await #expect(throws: RecipesError.self) {
            try await repository.add(draft)
        }

        #expect(error == .invalidDraft)
        var iterator = repository.recipes().makeAsyncIterator()
        let stored = await iterator.next()
        #expect(stored?.map(\.title) == ["Pizza"])
    }

    @Test
    func refreshKeepsTheRecipes() async throws {
        let seeded = makeRecipe(id: 1, title: "Pizza")
        let repository = InMemoryRecipesRepository(recipes: [seeded])

        try await repository.refresh()

        let stored = try await repository.recipe(id: RecipeID(rawValue: 1))
        #expect(stored == seeded)
    }

    @Test
    func samplesAreNotEmptyAndHaveUniqueIDs() {
        #expect(!RecipeSamples.all.isEmpty)
        #expect(Set(RecipeSamples.all.map(\.id)).count == RecipeSamples.all.count)
    }
}
