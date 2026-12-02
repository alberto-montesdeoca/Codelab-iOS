import Foundation
import RecipesDomain

/// The name of the cuisine shown for recipes the user creates and for entities without one.
let otherCuisineName = "Other"

extension RecipeEntity {
    /// The recipe as the domain layer sees it.
    var domainRecipe: Recipe {
        Recipe(
            id: RecipeID(rawValue: id),
            title: title,
            cuisine: Cuisine(name: cuisine?.name ?? otherCuisineName),
            totalMinutes: totalMinutes,
            difficulty: difficulty.flatMap(Difficulty.init(rawValue:)),
            ingredients: ingredients,
            steps: steps,
            imageURL: imageURL.flatMap(URL.init(string:)),
            servings: servings,
            rating: rating,
            isFavorite: isFavorite,
            isUserCreated: isUserCreated
        )
    }

    /// Copies the fields a server refresh owns from `recipe`, leaving the favourite flag alone.
    func update(from recipe: Recipe, cuisine: CuisineEntity) {
        title = recipe.title
        self.cuisine = cuisine
        totalMinutes = recipe.totalMinutes
        difficulty = recipe.difficulty?.rawValue
        ingredients = recipe.ingredients
        steps = recipe.steps
        imageURL = recipe.imageURL?.absoluteString
        servings = recipe.servings
        rating = recipe.rating
    }

    /// Creates an entity from a domain recipe.
    convenience init(_ recipe: Recipe, cuisine: CuisineEntity) {
        self.init(
            id: recipe.id.rawValue,
            title: recipe.title,
            cuisine: cuisine,
            totalMinutes: recipe.totalMinutes,
            difficulty: recipe.difficulty?.rawValue,
            ingredients: recipe.ingredients,
            steps: recipe.steps,
            imageURL: recipe.imageURL?.absoluteString,
            servings: recipe.servings,
            rating: recipe.rating,
            isFavorite: recipe.isFavorite,
            isUserCreated: recipe.isUserCreated
        )
    }
}
