import RecipesDomain
import SwiftUI

/// The recipe detail screen: connects `RecipeDetailViewModel` to the recipe's content.
struct RecipeDetailView: View {
    @State private var viewModel: RecipeDetailViewModel

    init(id: RecipeID, repository: any RecipesRepository) {
        _viewModel = State(initialValue: RecipeDetailViewModel(id: id, repository: repository))
    }

    var body: some View {
        Group {
            switch viewModel.state {
            case .loading:
                ProgressView("Loading recipe")
            case .notFound:
                ContentUnavailableView("Recipe not found", systemImage: "questionmark.circle")
            case .failed(let error):
                ContentUnavailableView {
                    Label("Could not load the recipe", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(error.message)
                } actions: {
                    Button("Retry") { Task { await viewModel.retry() } }
                }
            case .loaded(let recipe):
                RecipeDetailContentView(recipe: recipe)
            }
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task { await viewModel.load() }
    }
}

private struct RecipeDetailContentView: View {
    let recipe: Recipe

    var body: some View {
        List {
            Section {
                LabeledContent("Cuisine", value: recipe.cuisine.name)
                LabeledContent("Time", value: "\(recipe.totalMinutes) min")
                if let servings = recipe.servings {
                    LabeledContent("Servings", value: "\(servings)")
                }
            }
            Section {
                ForEach(Array(recipe.ingredients.enumerated()), id: \.offset) { _, ingredient in
                    Text(ingredient)
                }
            } header: {
                Text("Ingredients").accessibilityAddTraits(.isHeader)
            }
            Section {
                ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                    Text("\(index + 1). \(step)")
                }
            } header: {
                Text("Steps").accessibilityAddTraits(.isHeader)
            }
            if let notes = recipe.notes {
                Section {
                    Text(notes)
                } header: {
                    Text("Notes").accessibilityAddTraits(.isHeader)
                }
            }
        }
        .navigationTitle(recipe.title)
    }
}

#Preview("With notes") {
    NavigationStack {
        RecipeDetailView(id: RecipeSamples.all[0].id, repository: InMemoryRecipesRepository())
    }
}

#Preview("Without notes") {
    NavigationStack {
        RecipeDetailView(
            id: RecipeSamples.all.first { $0.notes == nil }?.id ?? RecipeSamples.all[0].id,
            repository: InMemoryRecipesRepository()
        )
    }
}
