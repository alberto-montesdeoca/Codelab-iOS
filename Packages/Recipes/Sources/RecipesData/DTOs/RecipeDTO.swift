/// One recipe as returned by the DummyJSON `GET /recipes` endpoint.
///
/// Mirrors the wire format: property names match the API keys, and only the fields the app
/// uses are declared. Conversions such as `difficulty` to an enum or `image` to a `URL`
/// belong to the mapper.
struct RecipeDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let image: String
    let prepTimeMinutes: Int
    let cookTimeMinutes: Int
    let servings: Int
    let difficulty: String
    let cuisine: String
    let rating: Double
    let ingredients: [String]
    let instructions: [String]
}
