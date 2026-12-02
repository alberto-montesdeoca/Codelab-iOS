import RecipesDomain
import SwiftUI

/// The entry view of the recipes feature.
///
/// The app injects the repository and settings behind their domain protocols, so this target
/// never sees the data layer. It shows the list and the selected recipe's detail in a
/// `NavigationSplitView`, which collapses to a stack on narrow widths.
public struct RecipesRootView: View {
    private let repository: any RecipesRepository
    @State private var listViewModel: RecipeListViewModel

    /// Creates the root view over `repository` and `settings`.
    public init(repository: any RecipesRepository, settings: any RecipeSettings) {
        self.repository = repository
        _listViewModel = State(initialValue: RecipeListViewModel(repository: repository, settings: settings))
    }

    public var body: some View {
        NavigationSplitView {
            RecipeListView(viewModel: listViewModel, repository: repository)
        } detail: {
            if let id = listViewModel.selection {
                RecipeDetailView(id: id, repository: repository)
                    .id(id)
            } else {
                ContentUnavailableView("Select a recipe", systemImage: "fork.knife")
            }
        }
    }
}

#Preview {
    RecipesRootView(repository: InMemoryRecipesRepository(), settings: InMemoryRecipeSettings())
}
