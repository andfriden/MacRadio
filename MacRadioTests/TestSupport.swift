import Foundation
import XCTest
@testable import MacRadio

final class MockURLProtocol: URLProtocol {

    typealias Handler = (URLRequest) throws -> (
        HTTPURLResponse,
        Data
    )

    private static let lock = NSLock()
    private static var storedHandler: Handler?
    private static var storedRequests: [URLRequest] = []

    static var handler: Handler? {
        get {
            lock.lock()
            defer { lock.unlock() }
            return storedHandler
        }
        set {
            lock.lock()
            storedHandler = newValue
            lock.unlock()
        }
    }

    static var requests: [URLRequest] {
        lock.lock()
        defer { lock.unlock() }
        return storedRequests
    }

    static func reset() {
        lock.lock()
        storedHandler = nil
        storedRequests = []
        lock.unlock()
    }

    override class func canInit(
        with request: URLRequest
    ) -> Bool {
        true
    }

    override class func canonicalRequest(
        for request: URLRequest
    ) -> URLRequest {
        request
    }

    override func startLoading() {
        let currentRequest = request

        Self.lock.lock()
        Self.storedRequests.append(currentRequest)
        let currentHandler = Self.storedHandler
        Self.lock.unlock()

        guard let currentHandler else {
            client?.urlProtocol(
                self,
                didFailWithError: URLError(.unsupportedURL)
            )
            return
        }

        do {
            let (response, data) = try currentHandler(
                currentRequest
            )

            client?.urlProtocol(
                self,
                didReceive: response,
                cacheStoragePolicy: .notAllowed
            )
            client?.urlProtocol(
                self,
                didLoad: data
            )
            client?.urlProtocolDidFinishLoading(
                self
            )
        } catch {
            client?.urlProtocol(
                self,
                didFailWithError: error
            )
        }
    }

    override func stopLoading() {}
}

enum TestDefaults {

    static func make() -> (
        defaults: UserDefaults,
        suiteName: String
    ) {
        let suiteName =
            "MacRadioTests.\(UUID().uuidString)"

        let defaults = UserDefaults(
            suiteName: suiteName
        )!

        defaults.removePersistentDomain(
            forName: suiteName
        )

        return (defaults, suiteName)
    }

    static func clean(
        _ defaults: UserDefaults,
        suiteName: String
    ) {
        defaults.removePersistentDomain(
            forName: suiteName
        )
    }
}

func makeHTTPResponse(
    for request: URLRequest,
    statusCode: Int = 200,
    headers: [String: String] = [:]
) -> HTTPURLResponse {
    HTTPURLResponse(
        url: request.url!,
        statusCode: statusCode,
        httpVersion: nil,
        headerFields: headers
    )!
}

func makeTestStation(
    id: UUID = UUID(),
    name: String = "Test Station",
    streamURL: String = "http://127.0.0.1:1/stream"
) -> RadioStation {
    RadioStation(
        id: id,
        name: name,
        streamURL: URL(string: streamURL)!
    )
}

func makeTestSession() -> URLSession {
    let configuration =
        URLSessionConfiguration.ephemeral

    configuration.protocolClasses = [
        MockURLProtocol.self
    ]

    return URLSession(
        configuration: configuration
    )
}
