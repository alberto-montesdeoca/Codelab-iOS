/// One page of the DummyJSON `GET /recipes` response.
///
/// Declares `recipes` and `total`, which the repository uses to decide when it has fetched
/// everything. The request carries `limit` and `skip`; the response echoes are not read.
struct RecipesPageDTO: Decodable, Sendable {
    let recipes: [RecipeDTO]
    let total: Int
}
