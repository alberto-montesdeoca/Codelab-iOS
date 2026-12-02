import Foundation
import RecipesDomain

enum RecipeMapper {
    static func map(_ dto: RecipeDTO) -> Recipe {
        Recipe(
            id: RecipeID(rawValue: dto.id),
            title: dto.name,
            cuisine: Cuisine(name: dto.cuisine),
            totalMinutes: dto.prepTimeMinutes + dto.cookTimeMinutes,
            difficulty: Difficulty(rawValue: dto.difficulty),
            ingredients: dto.ingredients,
            steps: dto.instructions,
            imageURL: imageURL(from: dto.image),
            servings: dto.servings,
            rating: dto.rating
        )
    }

    /// Whether a DTO is usable: its name is not blank and neither time is negative.
    static func isValid(_ dto: RecipeDTO) -> Bool {
        !dto.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && dto.prepTimeMinutes >= 0
            && dto.cookTimeMinutes >= 0
    }

    /// Maps the valid DTOs and counts the ones it drops; the rest of the page still maps.
    static func mapValid(_ dtos: [RecipeDTO]) -> (recipes: [Recipe], droppedCount: Int) {
        let valid = dtos.filter(isValid)
        return (valid.map(map), dtos.count - valid.count)
    }

    private static func imageURL(from string: String) -> URL? {
        guard let url = URL(string: string), url.scheme == "https", url.host() != nil else {
            return nil
        }
        return url
    }
}
