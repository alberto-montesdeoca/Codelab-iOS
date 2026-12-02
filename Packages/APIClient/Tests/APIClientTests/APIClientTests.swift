import Foundation
import Testing
@testable import APIClient

@Suite struct APIClientTests {
    private let baseURL = URL(string: "https://example.com")!

    @Test func returnsTheBodyOfASuccessfulResponse() async throws {
        let body = Data("hello".utf8)
        let client = try APIClient(baseURL: baseURL, transport: { request in
            (body, Self.response(for: request, status: 200))
        })

        let data = try await client.get(path: "/items")

        #expect(data == body)
    }

    @Test func sendsAGetRequestWithPathAndQueryItems() async throws {
        let recorder = RequestRecorder()
        let client = try APIClient(baseURL: baseURL, transport: { request in
            await recorder.record(request)
            return (Data(), Self.response(for: request, status: 200))
        })

        _ = try await client.get(
            path: "/items",
            queryItems: [URLQueryItem(name: "limit", value: "20"), URLQueryItem(name: "skip", value: "40")]
        )

        let request = try #require(await recorder.requests.first)
        #expect(request.httpMethod == "GET")
        #expect(request.url?.absoluteString == "https://example.com/items?limit=20&skip=40")
    }

    @Test func sendsNoQueryWhenThereAreNoQueryItems() async throws {
        let recorder = RequestRecorder()
        let client = try APIClient(baseURL: baseURL, transport: { request in
            await recorder.record(request)
            return (Data(), Self.response(for: request, status: 200))
        })

        _ = try await client.get(path: "/items")

        let request = try #require(await recorder.requests.first)
        #expect(request.url?.absoluteString == "https://example.com/items")
    }

    @Test func throwsBadStatusForANonSuccessStatus() async throws {
        let client = try APIClient(baseURL: baseURL, transport: { request in
            (Data(), Self.response(for: request, status: 500))
        })

        let error = await #expect(throws: APIError.self) {
            try await client.get(path: "/items")
        }

        #expect(error == .badStatus(500))
    }

    @Test(arguments: [200, 299])
    func returnsTheBodyForSuccessStatusesAtTheBoundaries(status: Int) async throws {
        let body = Data("ok".utf8)
        let client = try APIClient(baseURL: baseURL, transport: { request in
            (body, Self.response(for: request, status: status))
        })

        #expect(try await client.get(path: "/items") == body)
    }

    @Test(arguments: [300, 404])
    func throwsBadStatusOutsideTheSuccessRange(status: Int) async throws {
        let client = try APIClient(baseURL: baseURL, transport: { request in
            (Data(), Self.response(for: request, status: status))
        })

        let error = await #expect(throws: APIError.self) {
            try await client.get(path: "/items")
        }

        #expect(error == .badStatus(status))
    }

    @Test(arguments: [URLError.Code.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed])
    func throwsOfflineForConnectivityFailures(code: URLError.Code) async throws {
        let client = try APIClient(baseURL: baseURL, transport: { _ in
            throw URLError(code)
        })

        let error = await #expect(throws: APIError.self) {
            try await client.get(path: "/items")
        }

        #expect(error == .offline)
    }

    @Test func aTimeoutPropagatesUnchanged() async throws {
        let client = try APIClient(baseURL: baseURL, transport: { _ in
            throw URLError(.timedOut)
        })

        let error = await #expect(throws: URLError.self) {
            try await client.get(path: "/items")
        }

        #expect(error?.code == .timedOut)
    }

    @Test func throwsInvalidResponseWhenTheResponseIsNotHTTP() async throws {
        let client = try APIClient(baseURL: baseURL, transport: { request in
            let url = try #require(request.url)
            let response = URLResponse(url: url, mimeType: nil, expectedContentLength: 0, textEncodingName: nil)
            return (Data(), response)
        })

        let error = await #expect(throws: APIError.self) {
            try await client.get(path: "/items")
        }

        #expect(error == .invalidResponse)
    }

    @Test func rejectsABaseURLThatIsNotHTTPS() throws {
        let error = #expect(throws: APIError.self) {
            try APIClient(baseURL: URL(string: "http://example.com")!, transport: { _ in (Data(), URLResponse()) })
        }

        #expect(error == .insecureBaseURL)
    }

    private static func response(for request: URLRequest, status: Int) -> URLResponse {
        HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
    }
}

private actor RequestRecorder {
    private(set) var requests: [URLRequest] = []

    func record(_ request: URLRequest) {
        requests.append(request)
    }
}
