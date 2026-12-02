import SwiftData

/// Creates the recipes `ModelContainer`; every store creation goes through here.
///
/// - Parameter inMemory: `true` keeps the data in memory only, for tests and previews.
func makeRecipesContainer(inMemory: Bool) throws -> ModelContainer {
    let schema = Schema(versionedSchema: CurrentSchema.self)
    let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
    return try ModelContainer(for: schema, configurations: [configuration])
}
