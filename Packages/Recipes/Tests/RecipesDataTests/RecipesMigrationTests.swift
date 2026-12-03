import Foundation
import RecipesDomain
import SwiftData
import Testing

@testable import RecipesData

/// Opens a real on-disk v1 store with the v2 schema and the migration plan.
///
/// An in-memory store never runs a migration, so these tests use a file in a temporary directory.
@Suite
struct RecipesMigrationTests {
    @Test
    func v1StoreOpensInV2WithBothRecipesIntactAndNoNotes() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appendingPathComponent("recipes.store")
        try createV1Store(at: storeURL)

        let container = try makeRecipesContainer(inMemory: false, storeURL: storeURL)

        let entities = try ModelContext(container).fetch(
            FetchDescriptor<RecipeEntity>(sortBy: [SortDescriptor(\.id, order: .reverse)])
        )
        let recipes = entities.map(RecipeEntityMapper.recipe(from:))
        let favourite = try #require(recipes.first { $0.id == RecipeID(rawValue: 1) })
        let userRecipe = try #require(recipes.first { $0.id == RecipeID(rawValue: -1) })
        #expect(recipes.count == 2)
        #expect(favourite.title == "Pizza")
        #expect(favourite.cuisine == Cuisine(name: "Italian"))
        #expect(favourite.isFavorite)
        #expect(!favourite.isUserCreated)
        #expect(favourite.ingredients == ["Dough", "Tomato"])
        #expect(userRecipe.title == "Toast")
        #expect(userRecipe.isUserCreated)
        #expect(!userRecipe.isFavorite)
        #expect(recipes.allSatisfy { $0.notes == nil })
    }

    @Test
    func recipeSavedWithNotesInV2ReadsThemBack() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appendingPathComponent("recipes.store")
        let recipe = Recipe(
            id: RecipeID(rawValue: 7),
            title: "Soup",
            cuisine: Cuisine(name: "French"),
            totalMinutes: 20,
            difficulty: .easy,
            ingredients: ["Water"],
            steps: ["Boil"],
            imageURL: nil,
            servings: 2,
            rating: nil,
            notes: "Add salt at the end."
        )
        do {
            let container = try makeRecipesContainer(inMemory: false, storeURL: storeURL)
            let context = ModelContext(container)
            let cuisine = CuisineEntity(name: "French")
            context.insert(cuisine)
            context.insert(RecipeEntityMapper.entity(from: recipe, cuisine: cuisine))
            try context.save()
        }

        let reopened = try makeRecipesContainer(inMemory: false, storeURL: storeURL)

        let stored = try #require(try ModelContext(reopened).fetch(FetchDescriptor<RecipeEntity>()).first)
        #expect(RecipeEntityMapper.recipe(from: stored) == recipe)
    }

    private func makeTemporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("RecipesMigrationTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    /// Writes a store with the frozen v1 schema: one favourite server recipe and one user recipe.
    private func createV1Store(at url: URL) throws {
        let schema = Schema(versionedSchema: RecipesSchemaV1.self)
        let container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, url: url)]
        )
        let context = ModelContext(container)
        let italian = RecipesSchemaV1.CuisineEntity(name: "Italian")
        let other = RecipesSchemaV1.CuisineEntity(name: "Other")
        context.insert(italian)
        context.insert(other)
        context.insert(
            RecipesSchemaV1.RecipeEntity(
                id: 1, title: "Pizza", cuisine: italian, totalMinutes: 35, difficulty: "Easy",
                ingredients: ["Dough", "Tomato"], steps: ["Bake"], imageURL: nil, servings: 4,
                rating: 4.6, isFavorite: true, isUserCreated: false
            )
        )
        context.insert(
            RecipesSchemaV1.RecipeEntity(
                id: -1, title: "Toast", cuisine: other, totalMinutes: 5, difficulty: "Easy",
                ingredients: ["Bread"], steps: [], imageURL: nil, servings: nil,
                rating: nil, isFavorite: false, isUserCreated: true
            )
        )
        try context.save()
    }
}
