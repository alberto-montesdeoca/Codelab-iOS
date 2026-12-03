import Foundation
import RecipesData
import RecipesDomain

/// The app's dependency graph: the repository and settings the features receive.
///
/// This is the only file in the app that names the real repository, so replacing it with the
/// fake is a change in `init(arguments:)` and nowhere else. Features only see the domain
/// protocols.
struct AppDependencies {
    /// The launch argument that selects the in-memory fake repository in debug builds.
    static let fakeLaunchArgument = "-UITestFake"

    let repository: any RecipesRepository
    let settings: any RecipeSettings

    /// Builds the graph for a launch with `arguments`.
    ///
    /// - Throws: ``RecipesError`` when the real repository cannot be created.
    init(arguments: [String] = ProcessInfo.processInfo.arguments) throws {
        #if DEBUG
        if arguments.contains(Self.fakeLaunchArgument) {
            repository = InMemoryRecipesRepository.uiTestFake()
            settings = InMemoryRecipeSettings()
            return
        }
        #endif
        repository = try DefaultRecipesRepository.live()
        settings = UserDefaultsRecipeSettings()
    }
}
