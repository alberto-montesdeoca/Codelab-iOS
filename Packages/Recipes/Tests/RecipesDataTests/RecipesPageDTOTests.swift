import Foundation
import Testing
@testable import RecipesData

@Suite struct RecipesPageDTOTests {
    @Test func decodesRecipesAndSkipsUndeclaredKeys() throws {
        let dto = try JSONDecoder().decode(RecipesPageDTO.self, from: Data(Fixture.page.utf8))

        #expect(dto.recipes.count == 1)
        #expect(dto.recipes.first?.id == 1)
    }

    @Test func decodesPagingFields() throws {
        let dto = try JSONDecoder().decode(RecipesPageDTO.self, from: Data(Fixture.page.utf8))

        #expect(dto.total == 50)
        #expect(dto.skip == 0)
        #expect(dto.limit == 20)
    }

    @Test func decodingFailsWhenRecipesIsMissing() {
        let error = #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(RecipesPageDTO.self, from: Data(Fixture.missingRecipes.utf8))
        }
        guard case .keyNotFound(let key, _)? = error else {
            Issue.record("Expected keyNotFound, got \(String(describing: error))")
            return
        }
        #expect(key.stringValue == "recipes")
    }
}

private enum Fixture {
    static let page = #"""
    {
      "recipes": [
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
      ],
      "total": 50,
      "skip": 0,
      "limit": 20
    }
    """#

    static let missingRecipes = #"""
    { "total": 0 }
    """#
}
