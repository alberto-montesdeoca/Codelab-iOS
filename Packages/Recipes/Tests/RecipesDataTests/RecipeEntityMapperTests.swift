import Foundation
import RecipesDomain
import Testing

@testable import RecipesData

@Suite
struct RecipeEntityMapperTests {
    private func makeRecipe(notes: String?, isFavorite: Bool = false) -> Recipe {
        Recipe(
            id: RecipeID(rawValue: 3),
            title: "Soup",
            cuisine: Cuisine(name: "French"),
            totalMinutes: 20,
            difficulty: .medium,
            ingredients: ["Water", "Salt"],
            steps: ["Boil"],
            imageURL: URL(string: "https://example.com/3.jpg"),
            servings: 2,
            rating: 4.1,
            isFavorite: isFavorite,
            isUserCreated: true,
            notes: notes
        )
    }

    @Test(arguments: [nil, "Add salt last."] as [String?])
    func roundTripKeepsEveryField(notes: String?) {
        let recipe = makeRecipe(notes: notes, isFavorite: true)

        let entity = RecipeEntityMapper.entity(from: recipe, cuisine: CuisineEntity(name: "French"))

        #expect(RecipeEntityMapper.recipe(from: entity) == recipe)
    }

    @Test
    func entityWithoutACuisineMapsToOther() {
        let entity = RecipeEntityMapper.entity(from: makeRecipe(notes: nil), cuisine: CuisineEntity(name: "French"))
        entity.cuisine = nil

        #expect(RecipeEntityMapper.recipe(from: entity).cuisine == Cuisine(name: RecipeEntityMapper.otherCuisineName))
    }

    @Test
    func updateLeavesFavouriteAndNotesAlone() {
        let entity = RecipeEntityMapper.entity(
            from: makeRecipe(notes: "Mine", isFavorite: true),
            cuisine: CuisineEntity(name: "French")
        )
        let refreshed = Recipe(
            id: RecipeID(rawValue: 3), title: "Soup du jour", cuisine: Cuisine(name: "French"),
            totalMinutes: 25, difficulty: .easy, ingredients: ["Water"], steps: ["Simmer"],
            imageURL: nil, servings: 4, rating: 4.8
        )

        RecipeEntityMapper.update(entity, from: refreshed, cuisine: CuisineEntity(name: "French"))

        #expect(entity.title == "Soup du jour")
        #expect(entity.totalMinutes == 25)
        #expect(entity.isFavorite)
        #expect(entity.notes == "Mine")
    }
}
