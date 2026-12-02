import Foundation
import SwiftData
import Testing

@testable import RecipesData

@Suite
struct RecipesSchemaTests {
    private func makeRecipe(id: Int, title: String, cuisine: CuisineEntity) -> RecipeEntity {
        RecipeEntity(
            id: id,
            title: title,
            cuisine: cuisine,
            totalMinutes: 30,
            difficulty: "Easy",
            ingredients: ["Flour", "Water"],
            steps: ["Mix", "Bake"],
            imageURL: nil,
            servings: 2,
            rating: 4.5,
            isFavorite: false,
            isUserCreated: false
        )
    }

    @Test
    func cuisineWithTwoRecipesSavesAndReadsBack() throws {
        let container = try makeRecipesContainer(inMemory: true)
        let context = ModelContext(container)
        let cuisine = CuisineEntity(name: "Italian")
        context.insert(cuisine)
        context.insert(makeRecipe(id: 1, title: "Pizza", cuisine: cuisine))
        context.insert(makeRecipe(id: 2, title: "Pasta", cuisine: cuisine))
        try context.save()

        let cuisines = try ModelContext(container).fetch(FetchDescriptor<CuisineEntity>())
        let recipes = try ModelContext(container).fetch(
            FetchDescriptor<RecipeEntity>(sortBy: [SortDescriptor(\.id)])
        )
        #expect(cuisines.map(\.name) == ["Italian"])
        #expect(cuisines.first?.recipes.count == 2)
        #expect(recipes.map(\.title) == ["Pizza", "Pasta"])
        #expect(recipes.first?.ingredients == ["Flour", "Water"])
        #expect(recipes.first?.cuisine?.name == "Italian")
        #expect(recipes.first?.isFavorite == false)
    }

    @Test
    func deletingCuisineKeepsItsRecipesWithoutACuisine() throws {
        let container = try makeRecipesContainer(inMemory: true)
        let context = ModelContext(container)
        let cuisine = CuisineEntity(name: "Italian")
        context.insert(cuisine)
        context.insert(makeRecipe(id: 1, title: "Pizza", cuisine: cuisine))
        context.insert(makeRecipe(id: 2, title: "Pasta", cuisine: cuisine))
        try context.save()

        let deleting = ModelContext(container)
        let stored = try #require(try deleting.fetch(FetchDescriptor<CuisineEntity>()).first)
        deleting.delete(stored)
        try deleting.save()

        let fresh = ModelContext(container)
        let recipes = try fresh.fetch(FetchDescriptor<RecipeEntity>(sortBy: [SortDescriptor(\.id)]))
        #expect(recipes.map(\.title) == ["Pizza", "Pasta"])
        #expect(recipes.allSatisfy { $0.cuisine == nil })
        #expect(try fresh.fetchCount(FetchDescriptor<CuisineEntity>()) == 0)
    }
}
