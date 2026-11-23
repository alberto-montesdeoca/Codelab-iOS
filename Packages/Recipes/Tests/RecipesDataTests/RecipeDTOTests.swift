import Foundation
import Testing
@testable import RecipesData

@Suite struct RecipeDTOTests {
    @Test func decodesEveryDeclaredFieldAndSkipsUndeclaredKeys() throws {
        let dto = try JSONDecoder().decode(RecipeDTO.self, from: Data(Fixture.recipe.utf8))

        #expect(dto.id == 1)
        #expect(dto.name == "Classic Margherita Pizza")
        #expect(dto.image == "https://cdn.dummyjson.com/recipe-images/1.webp")
        #expect(dto.prepTimeMinutes == 20)
        #expect(dto.cookTimeMinutes == 15)
        #expect(dto.servings == 4)
        #expect(dto.difficulty == "Easy")
        #expect(dto.cuisine == "Italian")
        #expect(dto.rating == 4.6)
        #expect(dto.ingredients == ["Pizza dough", "Tomato sauce", "Fresh mozzarella cheese"])
        #expect(
            dto.instructions == [
                "Preheat the oven to 475°F (245°C).",
                "Roll out the pizza dough and spread tomato sauce evenly.",
            ]
        )
    }

    @Test func decodingFailsWhenNameIsMissing() {
        let error = #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(RecipeDTO.self, from: Data(Fixture.missingName.utf8))
        }
        guard case .keyNotFound(let key, _)? = error else {
            Issue.record("Expected keyNotFound, got \(String(describing: error))")
            return
        }
        #expect(key.stringValue == "name")
    }

    @Test func decodingFailsWhenRatingIsAString() {
        let error = #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(RecipeDTO.self, from: Data(Fixture.ratingAsString.utf8))
        }
        guard case .typeMismatch(let type, let context)? = error else {
            Issue.record("Expected typeMismatch, got \(String(describing: error))")
            return
        }
        #expect(type is Double.Type)
        #expect(context.codingPath.map(\.stringValue) == ["rating"])
    }
}

private enum Fixture {
    static let recipe = #"""
    {
      "id": 1,
      "name": "Classic Margherita Pizza",
      "ingredients": ["Pizza dough", "Tomato sauce", "Fresh mozzarella cheese"],
      "instructions": [
        "Preheat the oven to 475°F (245°C).",
        "Roll out the pizza dough and spread tomato sauce evenly."
      ],
      "prepTimeMinutes": 20,
      "cookTimeMinutes": 15,
      "servings": 4,
      "difficulty": "Easy",
      "cuisine": "Italian",
      "caloriesPerServing": 300,
      "tags": ["Pizza", "Italian"],
      "userId": 45,
      "image": "https://cdn.dummyjson.com/recipe-images/1.webp",
      "rating": 4.6,
      "reviewCount": 3,
      "mealType": ["Dinner"]
    }
    """#

    static let missingName = #"""
    {
      "id": 1,
      "ingredients": ["Pizza dough"],
      "instructions": ["Preheat the oven to 475°F (245°C)."],
      "prepTimeMinutes": 20,
      "cookTimeMinutes": 15,
      "servings": 4,
      "difficulty": "Easy",
      "cuisine": "Italian",
      "image": "https://cdn.dummyjson.com/recipe-images/1.webp",
      "rating": 4.6
    }
    """#

    static let ratingAsString = #"""
    {
      "id": 1,
      "name": "Classic Margherita Pizza",
      "ingredients": ["Pizza dough"],
      "instructions": ["Preheat the oven to 475°F (245°C)."],
      "prepTimeMinutes": 20,
      "cookTimeMinutes": 15,
      "servings": 4,
      "difficulty": "Easy",
      "cuisine": "Italian",
      "image": "https://cdn.dummyjson.com/recipe-images/1.webp",
      "rating": "high"
    }
    """#
}
