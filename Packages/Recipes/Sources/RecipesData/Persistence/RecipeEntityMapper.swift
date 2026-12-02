import Foundation
import RecipesDomain

/// Converts between the SwiftData `RecipeEntity` and the domain `Recipe`.
enum RecipeEntityMapper {
    /// The name of the cuisine shown for recipes the user creates and for entities without one.
    static let otherCuisineName = "Other"

    /// The recipe as the domain layer sees it.
    static func recipe(from entity: RecipeEntity) -> Recipe {
        Recipe(
            id: RecipeID(rawValue: entity.id),
            title: entity.title,
            cuisine: Cuisine(name: entity.cuisine?.name ?? otherCuisineName),
            totalMinutes: entity.totalMinutes,
            difficulty: entity.difficulty.flatMap(Difficulty.init(rawValue:)),
            ingredients: entity.ingredients,
            steps: entity.steps,
            imageURL: entity.imageURL.flatMap(URL.init(string:)),
            servings: entity.servings,
            rating: entity.rating,
            isFavorite: entity.isFavorite,
            isUserCreated: entity.isUserCreated,
            notes: entity.notes
        )
    }

    /// Creates an entity from a domain recipe.
    static func entity(from recipe: Recipe, cuisine: CuisineEntity) -> RecipeEntity {
        RecipeEntity(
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
            isUserCreated: recipe.isUserCreated,
            notes: recipe.notes
        )
    }

    /// Copies the fields a server refresh owns from `recipe`, leaving the favourite flag and the
    /// notes alone.
    static func update(_ entity: RecipeEntity, from recipe: Recipe, cuisine: CuisineEntity) {
        entity.title = recipe.title
        entity.cuisine = cuisine
        entity.totalMinutes = recipe.totalMinutes
        entity.difficulty = recipe.difficulty?.rawValue
        entity.ingredients = recipe.ingredients
        entity.steps = recipe.steps
        entity.imageURL = recipe.imageURL?.absoluteString
        entity.servings = recipe.servings
        entity.rating = recipe.rating
    }
}
