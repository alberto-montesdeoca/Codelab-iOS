/// The ways a request made through ``APIClient`` can fail.
public enum APIError: Error, Equatable, Sendable {
    /// The device has no usable network connection.
    case offline
    /// The server answered with a status code outside 200 to 299.
    case badStatus(Int)
    /// The transport returned something that is not an HTTP response.
    case invalidResponse
    /// The base URL does not use `https`.
    case insecureBaseURL
}
