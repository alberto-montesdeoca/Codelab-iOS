import RecipesDomain
import SwiftUI

/// One row of the recipe list: title, cuisine, time, difficulty, and the favourite button.
///
/// At accessibility text sizes the row stacks vertically so no text is cut off.
struct RecipeRowView: View {
    let recipe: Recipe
    let onToggleFavorite: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var stacksVertically: Bool { dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        let layout = stacksVertically
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout())
        layout {
            textBlock
            if !stacksVertically { Spacer() }
            favoriteButton
        }
    }

    private var textBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            let titleLayout = stacksVertically
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(spacing: 6))
            titleLayout {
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
    }

    private var favoriteButton: some View {
        Button(action: onToggleFavorite) {
            Image(systemName: recipe.isFavorite ? "star.fill" : "star")
                .accessibilityHidden(true)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("Favourite, \(recipe.title)")
        .accessibilityValue(recipe.isFavorite ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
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

#Preview("Largest text") {
    List(RecipeSamples.all) { recipe in
        RecipeRowView(recipe: recipe, onToggleFavorite: {})
    }
    .environment(\.dynamicTypeSize, .accessibility5)
}
