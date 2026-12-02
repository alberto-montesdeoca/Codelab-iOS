import RecipesData
import RecipesDomain
import Testing

@testable import Cookbook_ios

@Suite @MainActor
struct AppDependenciesTests {
    @Test
    func theFakeLaunchArgumentSelectsTheInMemoryRepositoryInDebugBuilds() throws {
        let dependencies = try AppDependencies(arguments: ["Cookbook_ios", "-UITestFake"])

        #expect(dependencies.repository is InMemoryRecipesRepository)
        #expect(dependencies.settings is InMemoryRecipeSettings)
    }

    @Test
    func withoutTheArgumentTheRealRepositoryAndSettingsAreUsed() throws {
        let dependencies = try AppDependencies(arguments: ["Cookbook_ios"])

        #expect(dependencies.repository is DefaultRecipesRepository)
        #expect(dependencies.settings is UserDefaultsRecipeSettings)
    }
}
