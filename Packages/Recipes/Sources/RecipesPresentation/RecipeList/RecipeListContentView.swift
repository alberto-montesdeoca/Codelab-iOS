import RecipesDomain
import SwiftUI

/// Renders a `RecipeListState` with values and callbacks only; it knows no view model.
struct RecipeListContentView: View {
    let state: RecipeListState
    @Binding var selection: RecipeID?
    let onRetry: () -> Void
    let onRefresh: () async -> Void
    let onToggleFavorite: (Recipe) -> Void
    let onSetFavoritesOnly: (Bool) -> Void
    let onDismissBanner: () -> Void
    let onAdd: () -> Void

    var body: some View {
        Group {
            switch state {
            case .loading:
                ProgressView("Loading recipes")
            case .failed(let error):
                ContentUnavailableView {
                    Label("Couldn't load recipes", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(error.message)
                } actions: {
                    Button("Retry", action: onRetry)
                }
            case .content(let content):
                list(content)
            }
        }
        .navigationTitle("Recipes")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Add recipe", systemImage: "plus", action: onAdd)
            }
        }
    }

    private func list(_ content: RecipeListContent) -> some View {
        List(selection: $selection) {
            Section {
                StatsHeaderView(stats: content.stats)
                Toggle(
                    "Favourites only",
                    isOn: Binding(get: { content.favoritesOnly }, set: { onSetFavoritesOnly($0) })
                )
            }
            if let error = content.refreshError {
                Section {
                    HStack {
                        Text(error.message)
                        Spacer()
                        Button("Dismiss", action: onDismissBanner)
                            .buttonStyle(.borderless)
                    }
                    .foregroundStyle(.red)
                }
            }
            if content.recipes.isEmpty {
                ContentUnavailableView(
                    content.favoritesOnly ? "No favourites yet" : "No recipes",
                    systemImage: content.favoritesOnly ? "star" : "fork.knife"
                )
            } else {
                ForEach(content.recipes) { recipe in
                    RecipeRowView(recipe: recipe, onToggleFavorite: { onToggleFavorite(recipe) })
                        .tag(recipe.id)
                }
            }
        }
        .refreshable { await onRefresh() }
    }
}

private struct StatsHeaderView: View {
    let stats: CookbookStats

    var body: some View {
        HStack {
            stat("\(stats.totalRecipes)", "Recipes")
            Spacer()
            stat("\(stats.favoriteCount)", "Favourites")
            Spacer()
            stat(stats.averageMinutes.formatted(.number.precision(.fractionLength(0))), "Avg. minutes")
        }
    }

    private func stat(_ value: String, _ title: LocalizedStringKey) -> some View {
        VStack {
            Text(value).font(.title2.bold())
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
    }
}

private extension RecipesError {
    var message: String {
        switch self {
        case .offline: "You are offline. Check your connection and try again."
        case .server: "The server had a problem. Try again later."
        case .invalidData: "The server sent data the app cannot read."
        case .storage: "The recipes could not be saved on this device."
        case .invalidDraft: "The recipe is not valid."
        }
    }
}

private func previewContent(
    _ recipes: [Recipe], favoritesOnly: Bool = false, refreshError: RecipesError? = nil
) -> RecipeListState {
    .content(
        RecipeListContent(
            recipes: recipes,
            stats: CookbookStats(recipes: RecipeSamples.all),
            favoritesOnly: favoritesOnly,
            refreshError: refreshError
        )
    )
}

private func previewScreen(_ state: RecipeListState) -> some View {
    NavigationStack {
        RecipeListContentView(
            state: state,
            selection: .constant(nil),
            onRetry: {},
            onRefresh: {},
            onToggleFavorite: { _ in },
            onSetFavoritesOnly: { _ in },
            onDismissBanner: {},
            onAdd: {}
        )
    }
}

#Preview("Loading") { previewScreen(.loading) }
#Preview("Content") { previewScreen(previewContent(RecipeSamples.all, refreshError: .offline)) }
#Preview("Empty") { previewScreen(previewContent([], favoritesOnly: true)) }
#Preview("Error") { previewScreen(.failed(.offline)) }
