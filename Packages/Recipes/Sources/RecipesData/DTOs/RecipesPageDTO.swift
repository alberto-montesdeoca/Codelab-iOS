/// One page of the DummyJSON `GET /recipes` response.
///
/// Declares only `recipes`; paging fields (`total`, `skip`, `limit`) arrive when the app pages.
struct RecipesPageDTO: Decodable, Sendable {
    let recipes: [RecipeDTO]
}
