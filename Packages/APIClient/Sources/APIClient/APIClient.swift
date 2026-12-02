import Foundation

/// A small HTTPS-only client that sends `GET` requests to one base URL.
///
/// The client knows nothing about what it fetches: the caller supplies the path and the
/// query items, and decodes the returned bytes.
public struct APIClient: Sendable {
    /// Sends a request and returns the raw body with its response.
    public typealias Transport = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    private let baseURL: URL
    private let transport: Transport

    /// Creates a client for `baseURL`.
    ///
    /// - Parameters:
    ///   - baseURL: The root every request path is appended to. It must use `https`.
    ///   - transport: Sends the requests. Defaults to `URLSession.shared`; tests pass a stub.
    /// - Throws: ``APIError/insecureBaseURL`` when `baseURL` does not use `https`.
    public init(
        baseURL: URL,
        transport: @escaping Transport = { request in
            try await URLSession.shared.data(for: request)
        }
    ) throws {
        guard baseURL.scheme?.lowercased() == "https" else {
            throw APIError.insecureBaseURL
        }
        self.baseURL = baseURL
        self.transport = transport
    }

    /// Sends a `GET` request and returns the response body.
    ///
    /// - Parameters:
    ///   - path: The path appended to the base URL, such as `/items`.
    ///   - queryItems: The query items added to the URL.
    /// - Returns: The body of a response whose status is 200 to 299.
    /// - Throws: ``APIError/offline`` when there is no connection,
    ///   ``APIError/invalidResponse`` when the response is not HTTP, and
    ///   ``APIError/badStatus(_:)`` for any other status.
    public func get(path: String, queryItems: [URLQueryItem] = []) async throws -> Data {
        var url = baseURL.appending(path: path)
        if !queryItems.isEmpty {
            url.append(queryItems: queryItems)
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await transport(request)
        } catch let error as URLError where Self.offlineCodes.contains(error.code) {
            throw APIError.offline
        }

        guard let http = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        guard (200...299).contains(http.statusCode) else {
            throw APIError.badStatus(http.statusCode)
        }
        return data
    }

    private static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet,
        .networkConnectionLost,
        .dataNotAllowed,
    ]
}
