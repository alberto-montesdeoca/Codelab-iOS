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
}

extension RecipeMapperTests {
    struct DifficultyCase: Sendable, CustomTestStringConvertible {
        let raw: String
        let expected: Difficulty?

        var testDescription: String {
            "\"\(raw)\" → \(expected.map { "\($0)" } ?? "nil")"
        }
    }
}

private func makeDTO(
    difficulty: String = "Easy",
    image: String = "https://cdn.dummyjson.com/recipe-images/1.webp"
) -> RecipeDTO {
    RecipeDTO(
        id: 1,
        name: "Classic Margherita Pizza",
        image: image,
        prepTimeMinutes: 20,
        cookTimeMinutes: 15,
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
