import Foundation

/// A small fixed set of recipes for previews, tests, and the UI-test seed.
public enum RecipeSamples {
    /// The sample recipes, in display order.
    public static let all: [Recipe] = [
        Recipe(
            id: RecipeID(rawValue: 1),
            title: "Classic Margherita Pizza",
            cuisine: Cuisine(name: "Italian"),
            totalMinutes: 35,
            difficulty: .easy,
            ingredients: ["Pizza dough", "Tomato sauce", "Fresh mozzarella cheese"],
            steps: ["Preheat the oven.", "Roll out the dough and add the toppings.", "Bake until golden."],
            imageURL: URL(string: "https://cdn.dummyjson.com/recipe-images/1.webp"),
            servings: 4,
            rating: 4.6,
            notes: "A pizza stone gives the crust a crisper base."
        ),
        Recipe(
            id: RecipeID(rawValue: 2),
            title: "Vegetarian Stir-Fry",
            cuisine: Cuisine(name: "Asian"),
            totalMinutes: 30,
            difficulty: .medium,
            ingredients: ["Tofu", "Broccoli", "Soy sauce"],
            steps: ["Press the tofu.", "Stir-fry the vegetables.", "Add the sauce."],
            imageURL: URL(string: "https://cdn.dummyjson.com/recipe-images/2.webp"),
            servings: 3,
            rating: 4.7,
            isFavorite: true
        ),
        Recipe(
            id: RecipeID(rawValue: 3),
            title: "Chocolate Chip Cookies",
            cuisine: Cuisine(name: "American"),
            totalMinutes: 25,
            difficulty: .easy,
            ingredients: ["Butter", "Sugar", "Flour", "Chocolate chips"],
            steps: ["Mix the dough.", "Scoop onto a tray.", "Bake for 10 minutes."],
            imageURL: nil,
            servings: 12,
            rating: 4.9
        ),
        Recipe(
            id: RecipeID(rawValue: -1),
            title: "Garlic Toast",
            cuisine: Cuisine(name: "Other"),
            totalMinutes: 10,
            difficulty: .easy,
            ingredients: ["Bread", "Garlic", "Butter"],
            steps: [],
            imageURL: nil,
            servings: nil,
            rating: nil,
            isUserCreated: true
        ),
    ]
}
