import APIClient
import Foundation
import Testing
import RecipesDomain
@testable import RecipesData

@Suite struct RecipesErrorTranslationTests {
    struct Case: CustomTestStringConvertible, Sendable {
        let label: String
        let error: any Error
        let expected: RecipesError
        var testDescription: String { label }
    }

    static let cases: [Case] = [
        Case(label: "APIError.offline", error: APIError.offline, expected: .offline),
        Case(label: "APIError.badStatus", error: APIError.badStatus(500), expected: .server),
        Case(label: "APIError.invalidResponse", error: APIError.invalidResponse, expected: .server),
        Case(label: "URLError timeout", error: URLError(.timedOut), expected: .offline),
        Case(label: "URLError not connected", error: URLError(.notConnectedToInternet), expected: .offline),
        Case(label: "URLError connection lost", error: URLError(.networkConnectionLost), expected: .offline),
        Case(label: "URLError data not allowed", error: URLError(.dataNotAllowed), expected: .offline),
        Case(label: "URLError cannot connect", error: URLError(.cannotConnectToHost), expected: .offline),
        Case(label: "URLError cannot find host", error: URLError(.cannotFindHost), expected: .offline),
        Case(label: "URLError DNS failure", error: URLError(.dnsLookupFailed), expected: .offline),
        Case(label: "URLError other (bad URL)", error: URLError(.badURL), expected: .server),
        Case(label: "URLError cancelled", error: URLError(.cancelled), expected: .server),
        Case(label: "arbitrary error", error: ArbitraryError(), expected: .server),
        Case(label: "RecipesError passes through", error: RecipesError.storage, expected: .storage),
    ]

    @Test(arguments: cases)
    func translatesToTheExpectedDomainError(_ testCase: Case) {
        #expect(RecipesError(translating: testCase.error) == testCase.expected)
    }

    @Test func malformedJSONBecomesInvalidData() async throws {
        let context = DecodingError.Context(codingPath: [], debugDescription: "malformed")
        #expect(RecipesError(translating: DecodingError.dataCorrupted(context)) == .invalidData)
    }
}

private struct ArbitraryError: Error {}
