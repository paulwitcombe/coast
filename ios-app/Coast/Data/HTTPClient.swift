import Foundation

final class NoRedirectDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

enum HTTPClient {
    static let maxBytes = 5_000_000
    private static let redirectGuard = NoRedirectDelegate()

    static func session(preventRedirects: Bool) -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.urlCache = nil
        config.timeoutIntervalForRequest = 18
        config.httpCookieStorage = nil
        if preventRedirects {
            return URLSession(configuration: config, delegate: redirectGuard, delegateQueue: nil)
        }
        return URLSession(configuration: config)
    }

    static func get(_ url: URL, headers: [String: String] = [:], preventRedirects: Bool = false) async throws -> Data {
        guard url.scheme == "https" else { throw CoastDataError.insecureURL }
        var request = URLRequest(url: url)
        request.setValue("Coast/1.0 (iOS native)", forHTTPHeaderField: "User-Agent")
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }
        let (data, response) = try await session(preventRedirects: preventRedirects).data(for: request)
        if data.count > maxBytes { throw CoastDataError.responseTooLarge }
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw CoastDataError.http(http.statusCode)
        }
        return data
    }
}

enum CoastDataError: LocalizedError {
    case insecureURL
    case responseTooLarge
    case http(Int)
    case decoding
    case missingKey
    case noStation

    var errorDescription: String? {
        switch self {
        case .insecureURL: return "Only HTTPS sources are fetched"
        case .responseTooLarge: return "Response too large"
        case .http(let code): return "HTTP \(code)"
        case .decoding: return "Could not read the response"
        case .missingKey: return "Tide times need a free ADMIRALTY API key"
        case .noStation: return "No UK tidal station within 30 km of this location"
        }
    }
}
