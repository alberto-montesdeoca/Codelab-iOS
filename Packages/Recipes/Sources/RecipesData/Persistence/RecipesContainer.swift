import Foundation
import SwiftData

/// Creates the recipes `ModelContainer`; every store creation goes through here, so every store
/// opens with the migration plan.
///
/// - Parameters:
///   - inMemory: `true` keeps the data in memory only, for tests and previews.
///   - storeURL: The file of an on-disk store, or `nil` for the default location. Ignored when
///     `inMemory` is `true`.
func makeRecipesContainer(inMemory: Bool, storeURL: URL? = nil) throws -> ModelContainer {
    let schema = Schema(versionedSchema: CurrentSchema.self)
    let configuration = if let storeURL, !inMemory {
        ModelConfiguration(schema: schema, url: storeURL)
    } else {
        ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
    }
    return try ModelContainer(for: schema, migrationPlan: RecipesMigrationPlan.self, configurations: [configuration])
}
