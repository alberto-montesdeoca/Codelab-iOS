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

    private static func imageURL(from string: String) -> URL? {
        guard let url = URL(string: string), url.scheme == "https", url.host() != nil else {
            return nil
        }
        return url
    }
}
