import Testing

@testable import RecipesDomain

@Suite
struct CookbookStatsTests {
    @Test
    func anEmptyCookbookHasZeroForEveryFigure() {
        let stats = CookbookStats(recipes: [])

        #expect(stats.totalRecipes == 0)
        #expect(stats.favoriteCount == 0)
        #expect(stats.averageMinutes == 0)
    }

    @Test
    func countsTotalFavouritesAndAveragesTheMinutes() {
        let stats = CookbookStats(recipes: [
            makeRecipe(id: 1, minutes: 10, isFavorite: true),
            makeRecipe(id: 2, minutes: 20),
            makeRecipe(id: 3, minutes: 60),
        ])

        #expect(stats.totalRecipes == 3)
        #expect(stats.favoriteCount == 1)
        #expect(stats.averageMinutes == 30)
    }

    @Test
    func keepsTheFractionOfTheAverage() {
        let stats = CookbookStats(recipes: [
            makeRecipe(id: 1, minutes: 10),
            makeRecipe(id: 2, minutes: 15),
        ])

        #expect(stats.averageMinutes == 12.5)
    }
}

private func makeRecipe(id: Int, minutes: Int, isFavorite: Bool = false) -> Recipe {
    Recipe(
        id: RecipeID(rawValue: id),
        title: "Recipe \(id)",
        cuisine: Cuisine(name: "Italian"),
        totalMinutes: minutes,
        difficulty: .easy,
        ingredients: [],
        steps: [],
        imageURL: nil,
        servings: nil,
        rating: nil,
        isFavorite: isFavorite
    )
}
