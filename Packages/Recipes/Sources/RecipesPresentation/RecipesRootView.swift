import RecipesDomain
import SwiftUI

/// The entry view of the recipes feature.
///
/// The app injects the repository and settings behind their domain protocols, so this target
/// never sees the data layer. This is a placeholder: the screens replace it in later phases.
public struct RecipesRootView: View {
    private let repository: any RecipesRepository
    private let settings: any RecipeSettings

    /// Creates the root view over `repository` and `settings`.
    public init(repository: any RecipesRepository, settings: any RecipeSettings) {
        self.repository = repository
        self.settings = settings
    }

    public var body: some View {
        Text("Cookbook")
    }
}

#Preview {
    RecipesRootView(repository: InMemoryRecipesRepository(), settings: InMemoryRecipeSettings())
}
