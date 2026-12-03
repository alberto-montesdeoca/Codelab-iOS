import Foundation
import RecipesDomain
import Testing

@testable import RecipesData

@Suite
struct RecipesStoreTests {
    private func makeStore() throws -> RecipesStore {
        RecipesStore(modelContainer: try makeRecipesContainer(inMemory: true))
    }

    private func makeRecipe(id: Int, title: String, isFavorite: Bool = false) -> Recipe {
        Recipe(
            id: RecipeID(rawValue: id),
            title: title,
            cuisine: Cuisine(name: "Italian"),
            totalMinutes: 30,
            difficulty: .easy,
            ingredients: ["Flour"],
            steps: ["Mix"],
            imageURL: URL(string: "https://example.com/\(id).jpg"),
            servings: 2,
            rating: 4.5,
            isFavorite: isFavorite
        )
    }

    private func makeDraft(title: String = "Toast") -> RecipeDraft {
        RecipeDraft(title: title, minutes: 5, difficulty: .easy, ingredients: ["Bread"])
    }

    @Test
    func savedRecipesComeBackSortedByTitle() async throws {
        let store = try makeStore()
        try await store.save([makeRecipe(id: 1, title: "Pizza"), makeRecipe(id: 2, title: "Aioli")])

        var iterator = await store.recipes().makeAsyncIterator()
        let first = await iterator.next()
        #expect(first?.map(\.title) == ["Aioli", "Pizza"])
        #expect(first?.first == makeRecipe(id: 2, title: "Aioli"))
    }

    @Test
    func recipeLookupFindsByIDAndReturnsNilWhenMissing() async throws {
        let store = try makeStore()
        try await store.save([makeRecipe(id: 1, title: "Pizza")])

        #expect(try await store.recipe(id: RecipeID(rawValue: 1)) == makeRecipe(id: 1, title: "Pizza"))
        #expect(try await store.recipe(id: RecipeID(rawValue: 9)) == nil)
    }

    @Test
    func favouriteSurvivesSavingTheServerBatchAgain() async throws {
        let store = try makeStore()
        try await store.save([makeRecipe(id: 1, title: "Pizza")])
        try await store.setFavorite(true, for: RecipeID(rawValue: 1))

        try await store.save([makeRecipe(id: 1, title: "Pizza Margherita")])

        let recipe = try #require(try await store.recipe(id: RecipeID(rawValue: 1)))
        #expect(recipe.isFavorite)
        #expect(recipe.title == "Pizza Margherita")
    }

    @Test
    func notesSurviveSavingTheServerBatchAgain() async throws {
        let store = try makeStore()
        let withNotes = Recipe(
            id: RecipeID(rawValue: 1), title: "Pizza", cuisine: Cuisine(name: "Italian"),
            totalMinutes: 30, difficulty: .easy, ingredients: ["Flour"], steps: ["Mix"],
            imageURL: nil, servings: 2, rating: 4.5, notes: "Use a stone."
        )
        try await store.save([withNotes])

        try await store.save([makeRecipe(id: 1, title: "Pizza Margherita")])

        let recipe = try #require(try await store.recipe(id: RecipeID(rawValue: 1)))
        #expect(recipe.notes == "Use a stone.")
        #expect(recipe.title == "Pizza Margherita")
    }

    @Test
    func settingFavouriteToFalseClearsIt() async throws {
        let store = try makeStore()
        try await store.save([makeRecipe(id: 1, title: "Pizza")])
        try await store.setFavorite(true, for: RecipeID(rawValue: 1))
        try await store.setFavorite(false, for: RecipeID(rawValue: 1))

        #expect(try await store.recipe(id: RecipeID(rawValue: 1))?.isFavorite == false)
    }

    @Test
    func refreshKeepsUserRecipesAndRecipesMissingFromTheBatch() async throws {
        let store = try makeStore()
        try await store.save([makeRecipe(id: 1, title: "Pizza"), makeRecipe(id: 2, title: "Pasta")])
        let mine = try await store.addUserRecipe(makeDraft(title: "Toast"))

        try await store.save([makeRecipe(id: 1, title: "Pizza")])

        var iterator = await store.recipes().makeAsyncIterator()
        let titles = await iterator.next()?.map(\.title)
        #expect(titles == ["Pasta", "Pizza", "Toast"])
        #expect(try await store.recipe(id: mine.id)?.isUserCreated == true)
    }

    @Test
    func batchNeverOverwritesAUserRecipeWithTheSameID() async throws {
        let store = try makeStore()
        let mine = try await store.addUserRecipe(makeDraft(title: "Toast"))

        try await store.save([makeRecipe(id: mine.id.rawValue, title: "Imposter")])

        #expect(try await store.recipe(id: mine.id)?.title == "Toast")
    }

    @Test
    func twoUserRecipesGetIDsMinusOneAndMinusTwo() async throws {
        let store = try makeStore()
        try await store.save([makeRecipe(id: 7, title: "Pizza")])

        let first = try await store.addUserRecipe(makeDraft(title: "One"))
        let second = try await store.addUserRecipe(makeDraft(title: "Two"))

        #expect(first.id == RecipeID(rawValue: -1))
        #expect(second.id == RecipeID(rawValue: -2))
    }

    @Test
    func userRecipeUsesTheDraftFieldsAndTheOtherCuisine() async throws {
        let store = try makeStore()
        let draft = RecipeDraft(title: "Soup", minutes: 20, difficulty: .hard, ingredients: ["Water", "Salt"])

        let recipe = try await store.addUserRecipe(draft)

        #expect(recipe.title == "Soup")
        #expect(recipe.totalMinutes == 20)
        #expect(recipe.difficulty == .hard)
        #expect(recipe.ingredients == ["Water", "Salt"])
        #expect(recipe.cuisine == Cuisine(name: "Other"))
        #expect(recipe.isUserCreated)
        #expect(recipe.isFavorite == false)
    }

    @Test
    func streamEmitsTheSortedListFirstAndAgainAfterEachWrite() async throws {
        let store = try makeStore()
        try await store.save([makeRecipe(id: 1, title: "Pizza")])
        var iterator = await store.recipes().makeAsyncIterator()

        let initial = await iterator.next()
        try await store.save([makeRecipe(id: 2, title: "Aioli")])
        let afterSave = await iterator.next()
        try await store.setFavorite(true, for: RecipeID(rawValue: 1))
        let afterFavorite = await iterator.next()
        _ = try await store.addUserRecipe(makeDraft(title: "Toast"))
        let afterInsert = await iterator.next()

        #expect(initial?.map(\.title) == ["Pizza"])
        #expect(afterSave?.map(\.title) == ["Aioli", "Pizza"])
        #expect(afterFavorite?.map(\.isFavorite) == [false, true])
        #expect(afterInsert?.map(\.title) == ["Aioli", "Pizza", "Toast"])
    }

    @Test
    func everySubscriberReceivesEachEmission() async throws {
        let store = try makeStore()
        var first = await store.recipes().makeAsyncIterator()
        var second = await store.recipes().makeAsyncIterator()
        _ = await first.next()
        _ = await second.next()

        try await store.save([makeRecipe(id: 1, title: "Pizza")])

        #expect(await first.next()?.map(\.title) == ["Pizza"])
        #expect(await second.next()?.map(\.title) == ["Pizza"])
    }

    @Test
    func aConsumerThatStopsIteratingIsReleased() async throws {
        let store = try makeStore()
        let consumer = Task {
            for await _ in await store.recipes() {}
        }
        var registered = false
        for _ in 0..<100_000 {
            if await store.subscriberCount > 0 { registered = true; break }
            await Task.yield()
        }
        guard registered else {
            consumer.cancel()
            Issue.record("The consumer never registered as a subscriber")
            return
        }
        #expect(await store.subscriberCount == 1)

        consumer.cancel()
        await consumer.value

        for _ in 0..<100_000 where await store.subscriberCount > 0 { await Task.yield() }
        #expect(await store.subscriberCount == 0)
    }
}
