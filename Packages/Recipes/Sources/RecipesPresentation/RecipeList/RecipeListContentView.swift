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
        .onChange(of: refreshFailure) { _, failure in
            if let failure {
                AccessibilityNotification.Announcement(failure.text).post()
            }
        }
    }

    /// The error of a failed load or refresh, so a screen-reader user hears it as it appears.
    private var refreshFailure: RecipesError? {
        switch state {
        case .failed(let error): error
        case .content(let content): content.refreshError
        case .loading: nil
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
                    RefreshBannerView(error: error, onDismiss: onDismissBanner)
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

/// The refresh error with a Dismiss button. The icon, not only the text colour, marks it as an error.
private struct RefreshBannerView: View {
    let error: RecipesError
    let onDismiss: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout())
        layout {
            Label {
                Text(error.message)
            } icon: {
                Image(systemName: "exclamationmark.triangle")
                    .accessibilityHidden(true)
            }
            .foregroundStyle(.red)
            if !dynamicTypeSize.isAccessibilitySize { Spacer() }
            Button("Dismiss", action: onDismiss)
                .buttonStyle(.borderless)
        }
    }
}

private struct StatsHeaderView: View {
    let stats: CookbookStats

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout())
        layout {
            stat("\(stats.totalRecipes)", "Recipes")
            if !dynamicTypeSize.isAccessibilitySize { Spacer() }
            stat("\(stats.favoriteCount)", "Favourites")
            if !dynamicTypeSize.isAccessibilitySize { Spacer() }
            stat(stats.averageMinutes.formatted(.number.precision(.fractionLength(0))), "Avg. minutes")
        }
    }

    private func stat(_ value: String, _ title: LocalizedStringKey) -> some View {
        VStack {
            Text(value).font(.title2.bold())
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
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
#Preview("Largest text") {
    previewScreen(previewContent(RecipeSamples.all, refreshError: .offline))
        .environment(\.dynamicTypeSize, .accessibility5)
}
