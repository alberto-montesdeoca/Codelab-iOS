import RecipesDomain
import SwiftUI

/// The recipe list screen: connects `RecipeListViewModel` to `RecipeListContentView`.
struct RecipeListView: View {
    @Bindable var viewModel: RecipeListViewModel

    var body: some View {
        RecipeListContentView(
            state: viewModel.state,
            selection: $viewModel.selection,
            onRetry: { Task { await viewModel.refresh() } },
            onRefresh: { await viewModel.refresh() },
            onToggleFavorite: { recipe in Task { await viewModel.toggleFavorite(recipe) } },
            onSetFavoritesOnly: { viewModel.setFavoritesOnly($0) },
            onDismissBanner: { viewModel.dismissRefreshError() }
        )
        .task { await viewModel.start() }
    }
}

#Preview {
    NavigationStack {
        RecipeListView(
            viewModel: RecipeListViewModel(
                repository: InMemoryRecipesRepository(),
                settings: InMemoryRecipeSettings()
            )
        )
    }
}
