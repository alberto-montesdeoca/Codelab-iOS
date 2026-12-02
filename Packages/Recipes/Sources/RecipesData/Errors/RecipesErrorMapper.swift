import APIClient
import Foundation
import RecipesDomain

enum RecipesErrorMapper {
    /// Translates a transport or decoding failure into a domain error.
    ///
    /// - A `RecipesError` comes out unchanged.
    /// - `APIError.offline` and connectivity `URLError`s (no connection, lost connection, data
    ///   not allowed, timeout, cannot connect, cannot find host, DNS failure) map to `.offline`.
    /// - Any other `URLError`, other `APIError` cases and any unrecognised error map to `.server`.
    /// - `DecodingError` maps to `.invalidData`.
    static func map(_ error: any Error) -> RecipesError {
        switch error {
        case let error as RecipesError:
            error
        case let error as APIError:
            error == .offline ? .offline : .server
        case is DecodingError:
            .invalidData
        case let error as URLError:
            Self.offlineURLErrorCodes.contains(error.code) ? .offline : .server
        default:
            .server
        }
    }

    private static let offlineURLErrorCodes: Set<URLError.Code> = [
        .notConnectedToInternet,
        .networkConnectionLost,
        .dataNotAllowed,
        .timedOut,
        .cannotConnectToHost,
        .cannotFindHost,
        .dnsLookupFailed,
    ]
}
