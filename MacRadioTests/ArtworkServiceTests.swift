import XCTest
import AppKit
@testable import MacRadio

private func searchResponseData(
    _ results: [[String: Any]]
) throws -> Data {
    try JSONSerialization.data(
        withJSONObject: [
            "results": results
        ]
    )
}

private func searchResult(
    artist: String,
    title: String,
    artwork: String = "https://example.com/100x100bb.jpg"
) -> [String: Any] {
    [
        "artistName": artist,
        "trackName": title,
        "artworkUrl100": artwork
    ]
}

private func makePNGData() -> Data {
    let image = NSImage(
        size: NSSize(width: 1, height: 1)
    )

    image.lockFocus()
    NSColor.red.setFill()
    NSRect(
        x: 0,
        y: 0,
        width: 1,
        height: 1
    ).fill()
    image.unlockFocus()

    let tiff = image.tiffRepresentation!
    let representation = NSBitmapImageRep(
        data: tiff
    )!

    return representation.representation(
        using: .png,
        properties: [:]
    )!
}

final class ArtworkServiceTests: XCTestCase {

    @MainActor
    private func makeService() -> ArtworkService {
        ArtworkService(
            session: makeTestSession()
        )
    }

    @MainActor
    func testExactMatchReturnsHighResolutionArtwork()
        async throws {
        MockURLProtocol.reset()
        addTeardownBlock {
            MockURLProtocol.reset()
        }

        MockURLProtocol.handler = { request in
            let data = try searchResponseData([
                searchResult(
                    artist: "Artist",
                    title: "Song"
                )
            ])

            return (
                makeHTTPResponse(
                    for: request,
                    headers: [
                        "Content-Type":
                            "application/json"
                    ]
                ),
                data
            )
        }

        let service = makeService()

        let url = await service.artwork(
            for: Track(
                artist: "Artist",
                title: "Song",
                artworkURL: nil
            )
        )

        XCTAssertEqual(
            url?.absoluteString,
            "https://example.com/600x600bb.jpg"
        )

        let request = MockURLProtocol.requests.first!
        let queryItems = URLComponents(
            url: request.url!,
            resolvingAgainstBaseURL: false
        )?
        .queryItems ?? []

        XCTAssertEqual(
            queryItems.first {
                $0.name == "term"
            }?.value,
            "artist song"
        )
    }

    @MainActor
    func testUnrelatedResultReturnsNilAndCachesMiss()
        async throws {
        MockURLProtocol.reset()
        addTeardownBlock {
            MockURLProtocol.reset()
        }

        MockURLProtocol.handler = { request in
            let data = try searchResponseData([
                searchResult(
                    artist: "Other Artist",
                    title: "Different Song"
                )
            ])

            return (
                makeHTTPResponse(
                    for: request,
                    headers: [
                        "Content-Type":
                            "application/json"
                    ]
                ),
                data
            )
        }

        let service = makeService()
        let track = Track(
            artist: "Artist",
            title: "Song",
            artworkURL: nil
        )

        let first = await service.artwork(for: track)
        XCTAssertNil(first)

        let requestCount =
            MockURLProtocol.requests.count
        XCTAssertGreaterThan(requestCount, 0)

        let second = await service.artwork(for: track)
        XCTAssertNil(second)
        XCTAssertEqual(
            MockURLProtocol.requests.count,
            requestCount
        )
    }

    @MainActor
    func testFallsBackToNextStorefront() async throws {
        MockURLProtocol.reset()
        addTeardownBlock {
            MockURLProtocol.reset()
        }

        MockURLProtocol.handler = { request in
            let requestNumber =
                MockURLProtocol.requests.count

            let results: [[String: Any]]

            if requestNumber <= 1 {
                results = []
            } else {
                results = [
                    searchResult(
                        artist: "Artist",
                        title: "Song"
                    )
                ]
            }

            let data = try searchResponseData(
                results
            )

            return (
                makeHTTPResponse(
                    for: request,
                    headers: [
                        "Content-Type":
                            "application/json"
                    ]
                ),
                data
            )
        }

        let service = makeService()

        let url = await service.artwork(
            for: Track(
                artist: "Artist",
                title: "Song",
                artworkURL: nil
            )
        )

        XCTAssertNotNil(url)

        let countries = MockURLProtocol.requests
            .compactMap { request in
                URLComponents(
                    url: request.url!,
                    resolvingAgainstBaseURL: false
                )?
                .queryItems?
                .first {
                    $0.name == "country"
                }?
                .value
            }

        XCTAssertEqual(countries.count, 2)
        XCTAssertNotEqual(
            countries[0],
            countries[1]
        )
    }

    @MainActor
    func testMatchesTitleWithParentheticalAndFeaturedArtist()
        async throws {
        MockURLProtocol.reset()
        addTeardownBlock {
            MockURLProtocol.reset()
        }

        MockURLProtocol.handler = { request in
            let data = try searchResponseData([
                searchResult(
                    artist: "Artist feat. Guest",
                    title: "Song (Remastered 2011)"
                )
            ])

            return (
                makeHTTPResponse(
                    for: request,
                    headers: [
                        "Content-Type":
                            "application/json"
                    ]
                ),
                data
            )
        }

        let service = makeService()

        let url = await service.artwork(
            for: Track(
                artist: "Artist",
                title: "Song",
                artworkURL: nil
            )
        )

        XCTAssertNotNil(url)
    }

    @MainActor
    func testTitleOnlyTrackMatchesByTitle()
        async throws {
        MockURLProtocol.reset()
        addTeardownBlock {
            MockURLProtocol.reset()
        }

        MockURLProtocol.handler = { request in
            let data = try searchResponseData([
                searchResult(
                    artist: "Some Artist",
                    title: "Just Song"
                )
            ])

            return (
                makeHTTPResponse(
                    for: request,
                    headers: [
                        "Content-Type":
                            "application/json"
                    ]
                ),
                data
            )
        }

        let service = makeService()

        let url = await service.artwork(
            for: Track(
                artist: "",
                title: "Just Song",
                artworkURL: nil
            )
        )

        XCTAssertNotNil(url)
    }

    @MainActor
    func testTitleOnlyDoesNotMatchDifferentTitle()
        async throws {
        MockURLProtocol.reset()
        addTeardownBlock {
            MockURLProtocol.reset()
        }

        MockURLProtocol.handler = { request in
            let data = try searchResponseData([
                searchResult(
                    artist: "Some Artist",
                    title: "Other Song"
                )
            ])

            return (
                makeHTTPResponse(
                    for: request,
                    headers: [
                        "Content-Type":
                            "application/json"
                    ]
                ),
                data
            )
        }

        let service = makeService()

        let url = await service.artwork(
            for: Track(
                artist: "",
                title: "Just Song",
                artworkURL: nil
            )
        )

        XCTAssertNil(url)
    }

    @MainActor
    func testCachesFoundArtwork() async throws {
        MockURLProtocol.reset()
        addTeardownBlock {
            MockURLProtocol.reset()
        }

        MockURLProtocol.handler = { request in
            let data = try searchResponseData([
                searchResult(
                    artist: "Artist",
                    title: "Song"
                )
            ])

            return (
                makeHTTPResponse(
                    for: request,
                    headers: [
                        "Content-Type":
                            "application/json"
                    ]
                ),
                data
            )
        }

        let service = makeService()
        let track = Track(
            artist: "Artist",
            title: "Song",
            artworkURL: nil
        )

        let first = await service.artwork(for: track)
        let second = await service.artwork(for: track)

        XCTAssertNotNil(first)
        XCTAssertEqual(first, second)
        XCTAssertEqual(
            MockURLProtocol.requests.count,
            1
        )
    }

    @MainActor
    func testNetworkErrorReturnsNilWithoutCaching()
        async throws {
        MockURLProtocol.reset()
        addTeardownBlock {
            MockURLProtocol.reset()
        }

        MockURLProtocol.handler = { _ in
            throw URLError(.notConnectedToInternet)
        }

        let service = makeService()
        let track = Track(
            artist: "Artist",
            title: "Song",
            artworkURL: nil
        )

        let first = await service.artwork(for: track)
        XCTAssertNil(first)

        let firstRequestCount =
            MockURLProtocol.requests.count
        XCTAssertGreaterThan(firstRequestCount, 0)

        MockURLProtocol.handler = { request in
            let data = try searchResponseData([
                searchResult(
                    artist: "Artist",
                    title: "Song"
                )
            ])

            return (
                makeHTTPResponse(
                    for: request,
                    headers: [
                        "Content-Type":
                            "application/json"
                    ]
                ),
                data
            )
        }

        let second = await service.artwork(for: track)
        XCTAssertNotNil(second)
        XCTAssertGreaterThan(
            MockURLProtocol.requests.count,
            firstRequestCount
        )
    }

    @MainActor
    func testHTTPErrorReturnsNilWithoutCaching()
        async throws {
        MockURLProtocol.reset()
        addTeardownBlock {
            MockURLProtocol.reset()
        }

        MockURLProtocol.handler = { request in
            (
                makeHTTPResponse(
                    for: request,
                    statusCode: 500
                ),
                Data()
            )
        }

        let service = makeService()
        let track = Track(
            artist: "Artist",
            title: "Song",
            artworkURL: nil
        )

        let first = await service.artwork(for: track)
        XCTAssertNil(first)

        MockURLProtocol.handler = { request in
            let data = try searchResponseData([
                searchResult(
                    artist: "Artist",
                    title: "Song"
                )
            ])

            return (
                makeHTTPResponse(
                    for: request,
                    headers: [
                        "Content-Type":
                            "application/json"
                    ]
                ),
                data
            )
        }

        let second = await service.artwork(for: track)
        XCTAssertNotNil(second)
    }

    @MainActor
    func testInvalidJSONReturnsNilWithoutCaching()
        async throws {
        MockURLProtocol.reset()
        addTeardownBlock {
            MockURLProtocol.reset()
        }

        MockURLProtocol.handler = { request in
            (
                makeHTTPResponse(
                    for: request,
                    headers: [
                        "Content-Type":
                            "application/json"
                    ]
                ),
                Data("not json".utf8)
            )
        }

        let service = makeService()
        let track = Track(
            artist: "Artist",
            title: "Song",
            artworkURL: nil
        )

        let first = await service.artwork(for: track)
        XCTAssertNil(first)

        MockURLProtocol.handler = { request in
            let data = try searchResponseData([
                searchResult(
                    artist: "Artist",
                    title: "Song"
                )
            ])

            return (
                makeHTTPResponse(
                    for: request,
                    headers: [
                        "Content-Type":
                            "application/json"
                    ]
                ),
                data
            )
        }

        let second = await service.artwork(for: track)
        XCTAssertNotNil(second)
    }

    @MainActor
    func testEmptyResultsAreCachedAsNotFound()
        async throws {
        MockURLProtocol.reset()
        addTeardownBlock {
            MockURLProtocol.reset()
        }

        MockURLProtocol.handler = { request in
            let data = try searchResponseData([])

            return (
                makeHTTPResponse(
                    for: request,
                    headers: [
                        "Content-Type":
                            "application/json"
                    ]
                ),
                data
            )
        }

        let service = makeService()
        let track = Track(
            artist: "Artist",
            title: "Song",
            artworkURL: nil
        )

        let first = await service.artwork(for: track)
        XCTAssertNil(first)

        let requestCount =
            MockURLProtocol.requests.count
        XCTAssertGreaterThan(requestCount, 0)

        let second = await service.artwork(for: track)
        XCTAssertNil(second)
        XCTAssertEqual(
            MockURLProtocol.requests.count,
            requestCount
        )
    }

    @MainActor
    func testImageLoadHTTPErrorAllowsRetry()
        async throws {
        MockURLProtocol.reset()
        addTeardownBlock {
            MockURLProtocol.reset()
        }

        MockURLProtocol.handler = { request in
            (
                makeHTTPResponse(
                    for: request,
                    statusCode: 500
                ),
                Data()
            )
        }

        let service = makeService()
        let url = URL(
            string: "https://example.com/art.png"
        )!

        service.load(from: url)

        try await Task.sleep(
            nanoseconds: 30_000_000
        )

        XCTAssertNil(service.image)

        let pngData = makePNGData()

        MockURLProtocol.handler = { request in
            (
                makeHTTPResponse(
                    for: request,
                    headers: [
                        "Content-Type": "image/png"
                    ]
                ),
                pngData
            )
        }

        service.load(from: url)

        for _ in 0..<100 {
            if service.image != nil {
                break
            }

            try await Task.sleep(
                nanoseconds: 10_000_000
            )
        }

        XCTAssertNotNil(service.image)
    }

    @MainActor
    func testImageLoadInvalidDataLeavesImageNil()
        async throws {
        MockURLProtocol.reset()
        addTeardownBlock {
            MockURLProtocol.reset()
        }

        MockURLProtocol.handler = { request in
            (
                makeHTTPResponse(
                    for: request,
                    headers: [
                        "Content-Type": "image/png"
                    ]
                ),
                Data("not an image".utf8)
            )
        }

        let service = makeService()
        let url = URL(
            string: "https://example.com/broken.png"
        )!

        service.load(from: url)

        for _ in 0..<50 {
            if MockURLProtocol.requests.count > 0 {
                break
            }

            try await Task.sleep(
                nanoseconds: 10_000_000
            )
        }

        try await Task.sleep(
            nanoseconds: 30_000_000
        )

        XCTAssertNil(service.image)
    }

    @MainActor
    func testLoadsAndCachesImage() async throws {
        MockURLProtocol.reset()
        addTeardownBlock {
            MockURLProtocol.reset()
        }

        let pngData = makePNGData()

        MockURLProtocol.handler = { request in
            (
                makeHTTPResponse(
                    for: request,
                    headers: [
                        "Content-Type": "image/png"
                    ]
                ),
                pngData
            )
        }

        let service = makeService()
        let url = URL(
            string: "https://example.com/art.png"
        )!

        service.load(from: url)

        for _ in 0..<100 {
            if service.image != nil {
                break
            }

            try await Task.sleep(
                nanoseconds: 10_000_000
            )
        }

        XCTAssertNotNil(service.image)

        service.load(from: url)
        XCTAssertNotNil(service.image)
        XCTAssertEqual(
            MockURLProtocol.requests.count,
            1
        )
    }
}
