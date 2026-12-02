import Foundation
import SwiftData

/// The first version of the recipes store schema.
enum RecipesSchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] { [CuisineEntity.self, RecipeEntity.self] }

    @Model
    final class CuisineEntity {
        @Attribute(.unique) var name: String
        @Relationship(deleteRule: .nullify, inverse: \RecipeEntity.cuisine)
        var recipes: [RecipeEntity] = []

        init(name: String) {
            self.name = name
        }
    }

    @Model
    final class RecipeEntity {
        @Attribute(.unique) var id: Int
        var title: String
        var cuisine: CuisineEntity?
        var totalMinutes: Int
        var difficulty: String?
        var ingredients: [String]
        var steps: [String]
        var imageURL: String?
        var servings: Int?
        var rating: Double?
        var isFavorite: Bool
        var isUserCreated: Bool

        init(
            id: Int,
            title: String,
            cuisine: CuisineEntity?,
            totalMinutes: Int,
            difficulty: String?,
            ingredients: [String],
            steps: [String],
            imageURL: String?,
            servings: Int?,
            rating: Double?,
            isFavorite: Bool,
            isUserCreated: Bool
        ) {
            self.id = id
            self.title = title
            self.cuisine = cuisine
            self.totalMinutes = totalMinutes
            self.difficulty = difficulty
            self.ingredients = ingredients
            self.steps = steps
            self.imageURL = imageURL
            self.servings = servings
            self.rating = rating
            self.isFavorite = isFavorite
            self.isUserCreated = isUserCreated
        }
    }
}

typealias CurrentSchema = RecipesSchemaV1
typealias CuisineEntity = CurrentSchema.CuisineEntity
typealias RecipeEntity = CurrentSchema.RecipeEntity
