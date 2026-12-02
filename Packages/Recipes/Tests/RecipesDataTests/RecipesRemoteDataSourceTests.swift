import APIClient
import Foundation
import Testing
@testable import RecipesData

@Suite struct RecipesRemoteDataSourceTests {
    private let baseURL = URL(string: "https://example.com")!

    @Test func fetchPageDecodesTheStubbedPage() async throws {
        let dataSource = try makeDataSource { _ in Data(Fixture.page.utf8) }

        let page = try await dataSource.fetchPage(limit: 20, skip: 0)

        #expect(page.total == 50)
        #expect(page.recipes.count == 1)
        #expect(page.recipes.first?.name == "Soup")
    }

    @Test func fetchPageSendsLimitAndSkipToTheRecipesPath() async throws {
        let recorder = URLRecorder()
        let dataSource = try makeDataSource { url in
            await recorder.record(url)
            return Data(Fixture.page.utf8)
        }

        _ = try await dataSource.fetchPage(limit: 20, skip: 40)

        let url = try #require(await recorder.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(components.path == "/recipes")
        #expect(components.queryItems?.first { $0.name == "limit" }?.value == "20")
        #expect(components.queryItems?.first { $0.name == "skip" }?.value == "40")
    }

    @Test func fetchPageThrowsADecodingErrorForMalformedJSON() async throws {
        let dataSource = try makeDataSource { _ in Data("{}".utf8) }

        await #expect(throws: DecodingError.self) {
            try await dataSource.fetchPage(limit: 20, skip: 0)
        }
    }

    @Test func fetchPagePropagatesTheAPIError() async throws {
        let client = try APIClient(baseURL: baseURL, transport: { request in
            (Data(), HTTPURLResponse(url: request.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!)
        })
        let dataSource = RecipesRemoteDataSource(client: client)

        let error = await #expect(throws: APIError.self) {
            try await dataSource.fetchPage(limit: 20, skip: 0)
        }
        #expect(error == .badStatus(500))
    }

    private func makeDataSource(
        body: @escaping @Sendable (URL) async -> Data
    ) throws -> RecipesRemoteDataSource {
        let client = try APIClient(baseURL: baseURL, transport: { request in
            let url = try #require(request.url)
            let data = await body(url)
            let response = try #require(
                HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)
            )
            return (data, response)
        })
        return RecipesRemoteDataSource(client: client)
    }
}

private actor URLRecorder {
    private(set) var url: URL?
    func record(_ url: URL) { self.url = url }
}

private enum Fixture {
    static let page = #"""
    {
      "recipes": [
        {
          "id": 1,
          "name": "Soup",
          "ingredients": ["Water"],
          "instructions": ["Boil."],
          "prepTimeMinutes": 5,
          "cookTimeMinutes": 10,
          "servings": 2,
          "difficulty": "Easy",
          "cuisine": "Italian",
          "image": "https://cdn.dummyjson.com/recipe-images/1.webp",
          "rating": 4.5
        }
      ],
      "total": 50,
      "skip": 0,
      "limit": 20
    }
    """#
}
