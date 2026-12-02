import RecipesDomain
import SwiftUI

/// The recipe list screen: connects `RecipeListViewModel` to `RecipeListContentView`.
struct RecipeListView: View {
    @Bindable var viewModel: RecipeListViewModel
    let repository: any RecipesRepository
    @State private var form: RecipeFormViewModel?

    var body: some View {
        RecipeListContentView(
            state: viewModel.state,
            selection: $viewModel.selection,
            onRetry: { Task { await viewModel.refresh() } },
            onRefresh: { await viewModel.refresh() },
            onToggleFavorite: { recipe in Task { await viewModel.toggleFavorite(recipe) } },
            onSetFavoritesOnly: { viewModel.setFavoritesOnly($0) },
            onDismissBanner: { viewModel.dismissRefreshError() },
            onAdd: { form = RecipeFormViewModel(repository: repository) }
        )
        .sheet(isPresented: Binding(get: { form != nil }, set: { if !$0 { form = nil } })) {
            if let form {
                RecipeFormView(viewModel: form, onCancel: { self.form = nil }, onSaved: { self.form = nil })
            }
        }
        .task { await viewModel.start() }
    }
}

#Preview {
    NavigationStack {
        RecipeListView(
            viewModel: RecipeListViewModel(
                repository: InMemoryRecipesRepository(),
                settings: InMemoryRecipeSettings()
            ),
            repository: InMemoryRecipesRepository()
        )
    }
}
