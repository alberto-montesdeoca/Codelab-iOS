import RecipesDomain
import SwiftUI

/// One row of the recipe list: title, cuisine, time, difficulty, and the favourite button.
struct RecipeRowView: View {
    let recipe: Recipe
    let onToggleFavorite: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(recipe.title)
                        .font(.headline)
                    if recipe.isUserCreated {
                        Text("Yours")
                            .font(.caption.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.tint.opacity(0.2), in: Capsule())
                    }
                }
                Text(details)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            Spacer()
            Button(action: onToggleFavorite) {
                Image(systemName: recipe.isFavorite ? "star.fill" : "star")
                    .accessibilityHidden(true)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Favourite, \(recipe.title)")
            .accessibilityValue(recipe.isFavorite ? "On" : "Off")
            .accessibilityAddTraits(.isToggle)
        }
    }

    private var details: String {
        var parts = [recipe.cuisine.name, "\(recipe.totalMinutes) min"]
        if let difficulty = recipe.difficulty { parts.append(difficulty.rawValue) }
        return parts.joined(separator: " · ")
    }
}

#Preview {
    List(RecipeSamples.all) { recipe in
        RecipeRowView(recipe: recipe, onToggleFavorite: {})
    }
}
