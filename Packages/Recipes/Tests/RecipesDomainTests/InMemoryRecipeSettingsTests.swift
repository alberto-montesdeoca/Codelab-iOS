import Testing

@testable import RecipesDomain

@Suite
struct InMemoryRecipeSettingsTests {
    @Test
    func favoritesOnlyDefaultsToFalse() {
        #expect(InMemoryRecipeSettings().isFavoritesOnly == false)
    }

    @Test
    func startsWithTheGivenValue() {
        #expect(InMemoryRecipeSettings(isFavoritesOnly: true).isFavoritesOnly == true)
    }

    @Test
    func keepsTheValueItWasSetTo() {
        let settings = InMemoryRecipeSettings()

        settings.isFavoritesOnly = true
        #expect(settings.isFavoritesOnly == true)

        settings.isFavoritesOnly = false
        #expect(settings.isFavoritesOnly == false)
    }

    @Test
    func copiesShareTheSameStorage() {
        let settings = InMemoryRecipeSettings()
        let copy: any RecipeSettings = settings

        copy.isFavoritesOnly = true

        #expect(settings.isFavoritesOnly == true)
    }
}
