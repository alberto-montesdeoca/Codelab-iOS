import Foundation
import RecipesDomain
import Testing
@testable import RecipesData

@Suite struct RecipeMapperTests {
    @Test func mapsEveryField() {
        let recipe = RecipeMapper.map(makeDTO())

        let expected = Recipe(
            id: RecipeID(rawValue: 1),
            title: "Classic Margherita Pizza",
            cuisine: Cuisine(name: "Italian"),
            totalMinutes: 35,
            difficulty: .easy,
            ingredients: ["Pizza dough", "Tomato sauce", "Fresh mozzarella cheese"],
            steps: [
                "Preheat the oven to 475°F (245°C).",
                "Roll out the pizza dough and spread tomato sauce evenly.",
            ],
            imageURL: URL(string: "https://cdn.dummyjson.com/recipe-images/1.webp"),
            servings: 4,
            rating: 4.6
        )
        #expect(recipe == expected)
    }

    @Test(arguments: [
        DifficultyCase(raw: "Easy", expected: .easy),
        DifficultyCase(raw: "Medium", expected: .medium),
        DifficultyCase(raw: "Hard", expected: .hard),
        DifficultyCase(raw: "Expert", expected: nil),
        DifficultyCase(raw: "easy", expected: nil),
        DifficultyCase(raw: "", expected: nil),
    ])
    func mapsDifficulty(_ testCase: DifficultyCase) {
        let recipe = RecipeMapper.map(makeDTO(difficulty: testCase.raw))

        #expect(recipe.difficulty == testCase.expected)
        #expect(recipe.title == "Classic Margherita Pizza")
    }

    @Test(arguments: [
        "",
        "not a url",
        "/recipe-images/1.webp",
        "http://cdn.dummyjson.com/recipe-images/1.webp",
        "https:///recipe-images/1.webp",
    ])
    func dropsImageURLThatIsNotHTTPSWithHost(_ image: String) {
        let recipe = RecipeMapper.map(makeDTO(image: image))

        #expect(recipe.imageURL == nil)
    }

    @Test(arguments: [
        InvalidRowCase(label: "empty name", name: "", prep: 20, cook: 15),
        InvalidRowCase(label: "whitespace name", name: "  \n ", prep: 20, cook: 15),
        InvalidRowCase(label: "negative prep", name: "Soup", prep: -1, cook: 15),
        InvalidRowCase(label: "negative cook", name: "Soup", prep: 20, cook: -5),
    ])
    func dropsInvalidRows(_ testCase: InvalidRowCase) {
        let dto = makeDTO(name: testCase.name, prep: testCase.prep, cook: testCase.cook)

        #expect(RecipeMapper.isValid(dto) == false)
    }

    @Test func keepsZeroMinutes() {
        #expect(RecipeMapper.isValid(makeDTO(prep: 0, cook: 0)))
    }

    @Test func mapPageKeepsValidRowsAndCountsDroppedOnes() {
        let dtos = [
            makeDTO(id: 1),
            makeDTO(id: 2, name: " "),
            makeDTO(id: 3),
            makeDTO(id: 4, prep: -3),
        ]

        let result = RecipeMapper.mapValid(dtos)

        #expect(result.recipes.map(\.id.rawValue) == [1, 3])
        #expect(result.droppedCount == 2)
    }
}

extension RecipeMapperTests {
    struct InvalidRowCase: Sendable, CustomTestStringConvertible {
        let label: String
        let name: String
        let prep: Int
        let cook: Int

        var testDescription: String { label }
    }

    struct DifficultyCase: Sendable, CustomTestStringConvertible {
        let raw: String
        let expected: Difficulty?

        var testDescription: String {
            "\"\(raw)\" → \(expected.map { "\($0)" } ?? "nil")"
        }
    }
}

private func makeDTO(
    id: Int = 1,
    name: String = "Classic Margherita Pizza",
    prep: Int = 20,
    cook: Int = 15,
    difficulty: String = "Easy",
    image: String = "https://cdn.dummyjson.com/recipe-images/1.webp"
) -> RecipeDTO {
    RecipeDTO(
        id: id,
        name: name,
        image: image,
        prepTimeMinutes: prep,
        cookTimeMinutes: cook,
        servings: 4,
        difficulty: difficulty,
        cuisine: "Italian",
        rating: 4.6,
        ingredients: ["Pizza dough", "Tomato sauce", "Fresh mozzarella cheese"],
        instructions: [
            "Preheat the oven to 475°F (245°C).",
            "Roll out the pizza dough and spread tomato sauce evenly.",
        ]
    )
}
