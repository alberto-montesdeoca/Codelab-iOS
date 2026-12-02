/// One page of the DummyJSON `GET /recipes` response.
///
/// Declares `recipes` and the paging fields (`total`, `skip`, `limit`) the repository uses
/// to decide when it has fetched everything.
struct RecipesPageDTO: Decodable, Sendable {
    let recipes: [RecipeDTO]
    let total: Int
    let skip: Int
    let limit: Int
}
