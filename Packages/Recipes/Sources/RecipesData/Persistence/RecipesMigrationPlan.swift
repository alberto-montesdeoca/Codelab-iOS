import SwiftData

/// Moves a store from schema v1 to v2. The new `notes` attribute is optional, so a lightweight
/// stage fills it with `nil` on every existing recipe and needs no custom code.
enum RecipesMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [RecipesSchemaV1.self, RecipesSchemaV2.self] }

    static var stages: [MigrationStage] {
        [MigrationStage.lightweight(fromVersion: RecipesSchemaV1.self, toVersion: RecipesSchemaV2.self)]
    }
}
