import XCTest
@testable import MacRadio

final class ICYMetadataReaderTests: XCTestCase {

    @MainActor
    private func parse(
        _ string: String,
        encoding: String.Encoding = .utf8
    ) async -> String? {
        let expectation = expectation(
            description: "metadata callback"
        )
        var received: String?

        let reader = ICYMetadataReader()
        reader.onMetadataUpdate = { value in
            received = value
            expectation.fulfill()
        }

        reader.parse(
            string.data(using: encoding)!
        )

        await fulfillment(
            of: [expectation],
            timeout: 1
        )

        return received
    }

    @MainActor
    func testParsesSeparatedTrack() async {
        let value = await parse(
            "StreamTitle='Artist - Title';"
        )

        XCTAssertEqual(value, "Artist - Title")
    }

    @MainActor
    func testParsesKeyValueTrack() async {
        let value = await parse(
            "StreamTitle='title=\"Sorry\",artist=\"JUSTIN BIEBER\"';"
        )

        XCTAssertEqual(
            value,
            "JUSTIN BIEBER - Sorry"
        )
    }

    @MainActor
    func testParsesSeparatedTrackWithTextValue() async {
        let value = await parse(
            "StreamTitle='Artist - text=\"Title\" song_spot=\"x\"';"
        )

        XCTAssertEqual(value, "Artist - Title")
    }

    @MainActor
    func testParsesTitleOnlyWithoutSeparator() async {
        let value = await parse(
            "StreamTitle='Just a Song';"
        )

        XCTAssertEqual(value, "Just a Song")
    }

    @MainActor
    func testParsesTitleOnlyKeyValue() async {
        let value = await parse(
            "StreamTitle='title=\"Just a Song\",song_spot=\"x\"';"
        )

        XCTAssertEqual(value, "Just a Song")
    }

    @MainActor
    func testParsesApostropheInTitle() async {
        let value = await parse(
            "StreamTitle='Don't Stop';"
        )

        XCTAssertEqual(value, "Don't Stop")
    }

    @MainActor
    func testParsesCP1251Metadata() async {
        let value = await parse(
            "StreamTitle='Радио Рекорд - Привет';",
            encoding: .windowsCP1251
        )

        XCTAssertEqual(
            value,
            "Радио Рекорд - Привет"
        )
    }

    @MainActor
    func testParsesCP1252Metadata() async {
        let value = await parse(
            "StreamTitle='Beyoncé - Halo';",
            encoding: .windowsCP1252
        )

        XCTAssertEqual(
            value,
            "Beyoncé - Halo"
        )
    }

    @MainActor
    func testEmptyStreamTitleDeliversEmptyString() async {
        let value = await parse(
            "StreamTitle='';"
        )

        XCTAssertEqual(value, "")
    }

    @MainActor
    func testMissingStreamTitleDoesNotDeliverUpdate() async {
        let expectation = expectation(
            description: "no metadata callback"
        )
        expectation.isInverted = true

        let reader = ICYMetadataReader()
        reader.onMetadataUpdate = { _ in
            expectation.fulfill()
        }

        reader.parse(
            Data("OtherField='x';".utf8)
        )

        await fulfillment(
            of: [expectation],
            timeout: 0.1
        )
    }

    @MainActor
    func testUnterminatedStreamTitleParses() async {
        let value = await parse(
            "StreamTitle='Artist - Title"
        )

        XCTAssertEqual(value, "Artist - Title")
    }

    @MainActor
    func testGarbageDataDoesNotDeliverUpdate() async {
        let expectation = expectation(
            description: "no metadata callback"
        )
        expectation.isInverted = true

        let reader = ICYMetadataReader()
        reader.onMetadataUpdate = { _ in
            expectation.fulfill()
        }

        reader.parse(
            Data([0xFF, 0xFE, 0x00, 0x01])
        )

        await fulfillment(
            of: [expectation],
            timeout: 0.1
        )
    }

    @MainActor
    func testProbeCompletesWithNilOnNetworkError()
        async {
        let expectation = expectation(
            description: "probe completion"
        )

        var receivedInfo: ICYStreamInfo?
        var didComplete = false

        let reader = ICYMetadataReader()

        reader.probe(
            url: URL(
                string: "http://127.0.0.1:1/stream"
            )!
        ) { info in
            receivedInfo = info
            didComplete = true
            expectation.fulfill()
        }

        await fulfillment(
            of: [expectation],
            timeout: 12
        )

        XCTAssertTrue(didComplete)
        XCTAssertNil(receivedInfo)
    }

    @MainActor
    func testMalformedKeyValueWithoutTitleDoesNotDeliver()
        async {
        let expectation = expectation(
            description: "no metadata callback"
        )
        expectation.isInverted = true

        let reader = ICYMetadataReader()
        reader.onMetadataUpdate = { _ in
            expectation.fulfill()
        }

        reader.parse(
            Data(
                #"StreamTitle='artist="Someone";'"#.utf8
            )
        )

        await fulfillment(
            of: [expectation],
            timeout: 0.1
        )
    }

    @MainActor
    func testMalformedKeyValueWithEmptyArtistDoesNotDeliver()
        async {
        let expectation = expectation(
            description: "no metadata callback"
        )
        expectation.isInverted = true

        let reader = ICYMetadataReader()
        reader.onMetadataUpdate = { _ in
            expectation.fulfill()
        }

        reader.parse(
            Data(
                #"StreamTitle='title="Song",artist="";'"#.utf8
            )
        )

        await fulfillment(
            of: [expectation],
            timeout: 0.1
        )
    }

    @MainActor
    func testMalformedSeparatedTrackDoesNotDeliver()
        async {
        let expectation = expectation(
            description: "no metadata callback"
        )
        expectation.isInverted = true

        let reader = ICYMetadataReader()
        reader.onMetadataUpdate = { _ in
            expectation.fulfill()
        }

        reader.parse(
            Data(
                "StreamTitle='Artist - ';".utf8
            )
        )

        await fulfillment(
            of: [expectation],
            timeout: 0.1
        )
    }

    @MainActor
    func testLeadingSeparatorDoesNotDeliver() async {
        let expectation = expectation(
            description: "no metadata callback"
        )
        expectation.isInverted = true

        let reader = ICYMetadataReader()
        reader.onMetadataUpdate = { _ in
            expectation.fulfill()
        }

        reader.parse(
            Data(
                "StreamTitle=' - Title';".utf8
            )
        )

        await fulfillment(
            of: [expectation],
            timeout: 0.1
        )
    }

    @MainActor
    func testServiceOnlyMetadataDoesNotDeliver()
        async {
        let expectation = expectation(
            description: "no metadata callback"
        )
        expectation.isInverted = true

        let reader = ICYMetadataReader()
        reader.onMetadataUpdate = { _ in
            expectation.fulfill()
        }

        reader.parse(
            Data(
                #"StreamTitle='text="Lyrics";'"#.utf8
            )
        )

        await fulfillment(
            of: [expectation],
            timeout: 0.1
        )
    }

    @MainActor
    func testControlCharactersAreCleaned() async {
        let value = await parse(
            "StreamTitle='Artist\0 - Title';"
        )

        XCTAssertEqual(value, "Artist - Title")
    }

    @MainActor
    func testIcyMetadataIntervalValidation() {
        let reader = ICYMetadataReader()
        let url = URL(
            string: "https://example.com/stream"
        )!

        func interval(
            _ value: String?
        ) -> Int {
            var headers: [String: String] = [:]

            if let value {
                headers["icy-metaint"] = value
            }

            let response = HTTPURLResponse(
                url: url,
                statusCode: 200,
                httpVersion: nil,
                headerFields: headers
            )!

            return reader.icyMetadataInterval(
                from: response
            )
        }

        XCTAssertEqual(interval("8192"), 8192)
        XCTAssertEqual(interval(" 16384 "), 16384)
        XCTAssertEqual(interval("0"), 0)
        XCTAssertEqual(interval("-10"), 0)
        XCTAssertEqual(interval("invalid"), 0)
        XCTAssertEqual(
            interval("999999999"),
            0
        )
        XCTAssertEqual(interval(nil), 0)
    }

    func testDrainMetadataPacketsHandlesTruncatedData() {
        var buffer = Data([1, 2, 3])

        let packets =
            ICYMetadataReader.drainMetadataPackets(
                from: &buffer,
                metadataInterval: 4
            )

        XCTAssertTrue(packets.isEmpty)
        XCTAssertEqual(
            buffer,
            Data([1, 2, 3])
        )
    }

    func testDrainMetadataPacketsHandlesMultipleBlocks() {
        var buffer = Data()

        // Block 1: 3 audio bytes + length 1 (16 metadata bytes)
        buffer.append(contentsOf: [0xAA, 0xBB, 0xCC])
        buffer.append(1)
        buffer.append(contentsOf: Array(0..<16))

        // Block 2: 3 audio bytes + zero metadata length
        buffer.append(contentsOf: [0xDD, 0xEE, 0xFF])
        buffer.append(0)

        // Truncated block 3
        buffer.append(contentsOf: [0x11, 0x22, 0x33])
        buffer.append(1)
        buffer.append(contentsOf: Array(0..<5))

        let packets =
            ICYMetadataReader.drainMetadataPackets(
                from: &buffer,
                metadataInterval: 3
            )

        XCTAssertEqual(packets.count, 1)
        XCTAssertEqual(
            packets.first,
            Data(0..<16)
        )
        XCTAssertEqual(
            buffer,
            Data([
                0x11, 0x22, 0x33, 1,
                0, 1, 2, 3, 4
            ])
        )
    }

    func testDrainMetadataPacketsIgnoresZeroInterval() {
        var buffer = Data([1, 2, 3, 4])
        let original = buffer

        let packets =
            ICYMetadataReader.drainMetadataPackets(
                from: &buffer,
                metadataInterval: 0
            )

        XCTAssertTrue(packets.isEmpty)
        XCTAssertEqual(buffer, original)
    }

    func testDrainMetadataPacketsAllowsMaxLength() {
        var buffer = Data()

        buffer.append(0xAA)
        buffer.append(255)

        let metadata = Data(
            repeating: 0x42,
            count: 255 * 16
        )
        buffer.append(metadata)

        let packets =
            ICYMetadataReader.drainMetadataPackets(
                from: &buffer,
                metadataInterval: 1
            )

        XCTAssertEqual(packets.count, 1)
        XCTAssertEqual(packets.first, metadata)
        XCTAssertTrue(buffer.isEmpty)
    }

    @MainActor
    func testReaderDeallocatesAfterStart() async {
        weak var weakReader: ICYMetadataReader?

        autoreleasepool {
            var reader: ICYMetadataReader? =
                ICYMetadataReader()

            weakReader = reader
            reader?.start(
                url: URL(
                    string: "http://127.0.0.1:1/stream"
                )!
            )
            reader = nil
        }

        try? await Task.sleep(
            nanoseconds: 50_000_000
        )

        XCTAssertNil(weakReader)
    }
}

@MainActor
final class MetadataServiceTests: XCTestCase {

    private func makeService() -> MetadataService {
        MetadataService(
            artworkService: ArtworkService()
        )
    }

    func testParsesArtistAndTitle() {
        let service = makeService()

        let track = service.parseTrack(
            from: "Artist - Title"
        )

        XCTAssertEqual(track?.artist, "Artist")
        XCTAssertEqual(track?.title, "Title")
    }

    func testPreservesHyphenInsideArtistName() {
        let service = makeService()

        let track = service.parseTrack(
            from: "Jean-Michel Jarre - Oxygène"
        )

        XCTAssertEqual(
            track?.artist,
            "Jean-Michel Jarre"
        )
        XCTAssertEqual(track?.title, "Oxygène")
    }

    func testParsesTitleOnlyTrack() {
        let service = makeService()

        let track = service.parseTrack(
            from: "Just a Song"
        )

        XCTAssertEqual(track?.artist, "")
        XCTAssertEqual(track?.title, "Just a Song")
    }

    func testRejectsInvalidMetadataValues() {
        let service = makeService()

        XCTAssertNil(
            service.parseTrack(
                from: "Unknown - N/A"
            )
        )
        XCTAssertNil(
            service.parseTrack(
                from: "unk"
            )
        )
        XCTAssertNil(
            service.parseTrack(
                from: " - "
            )
        )
    }

    func testEmptyMetadataClearsCurrentTrack() {
        let service = makeService()

        service.currentTrack = Track(
            artist: "Artist",
            title: "Title",
            artworkURL: nil
        )

        service.handleMetadata("")

        XCTAssertNil(service.currentTrack)
    }

    func testDuplicateMetadataDoesNotReplaceTrack() {
        let service = makeService()

        let track = Track(
            artist: "Artist",
            title: "Title",
            artworkURL: nil
        )

        service.currentTrack = track
        service.handleMetadata("Artist - Title")

        XCTAssertEqual(
            service.currentTrack?.id,
            track.id
        )
    }

    func testMetadataServiceDeallocatesWithPendingArtwork()
        async {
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
                Data(#"{"results":[]}"#.utf8)
            )
        }

        weak var weakService: MetadataService?

        autoreleasepool {
            let artworkService = ArtworkService(
                session: makeTestSession()
            )

            var service: MetadataService? =
                MetadataService(
                    artworkService: artworkService
                )

            weakService = service
            service?.handleMetadata(
                "Artist - Title"
            )

            XCTAssertNotNil(service?.currentTrack)

            service = nil
        }

        try? await Task.sleep(
            nanoseconds: 50_000_000
        )

        XCTAssertNil(weakService)
    }

    func testStopClearsTrackAndReaderHandler() {
        let reader = ICYMetadataReader()
        let service = MetadataService(
            artworkService: ArtworkService(),
            metadataReader: reader
        )

        service.start(
            url: URL(
                string: "http://127.0.0.1:1/stream"
            )!
        )

        XCTAssertNotNil(reader.onMetadataUpdate)

        service.currentTrack = Track(
            artist: "Artist",
            title: "Title",
            artworkURL: nil
        )

        service.stop()

        XCTAssertNil(service.currentTrack)
        XCTAssertNil(reader.onMetadataUpdate)
    }

    func testStaleMetadataAfterStopIsIgnored()
        async {
        let reader = ICYMetadataReader()
        let service = MetadataService(
            artworkService: ArtworkService(),
            metadataReader: reader
        )

        service.start(
            url: URL(
                string: "http://127.0.0.1:1/stream"
            )!
        )

        let staleHandler = reader.onMetadataUpdate
        XCTAssertNotNil(staleHandler)

        service.stop()
        staleHandler?("Artist - Title")

        try? await Task.sleep(
            nanoseconds: 50_000_000
        )

        XCTAssertNil(service.currentTrack)
    }

    func testStaleMetadataAfterRestartIsIgnored()
        async {
        let reader = ICYMetadataReader()
        let service = MetadataService(
            artworkService: ArtworkService(),
            metadataReader: reader
        )
        let url = URL(
            string: "http://127.0.0.1:1/stream"
        )!

        service.start(url: url)
        let firstHandler = reader.onMetadataUpdate

        service.start(url: url)
        let secondHandler = reader.onMetadataUpdate

        XCTAssertNotNil(firstHandler)
        XCTAssertNotNil(secondHandler)

        service.currentTrack = Track(
            artist: "Current",
            title: "Track",
            artworkURL: nil
        )

        firstHandler?("")

        try? await Task.sleep(
            nanoseconds: 50_000_000
        )

        XCTAssertNotNil(service.currentTrack)

        secondHandler?("")

        try? await Task.sleep(
            nanoseconds: 50_000_000
        )

        XCTAssertNil(service.currentTrack)
    }

    func testMetadataServiceDeallocatesAfterStartWithNetworkFailure()
        async {
        weak var weakService: MetadataService?

        autoreleasepool {
            var service: MetadataService? =
                MetadataService(
                    artworkService: ArtworkService()
                )

            weakService = service
            service?.start(
                url: URL(
                    string: "http://127.0.0.1:1/stream"
                )!
            )
            service = nil
        }

        try? await Task.sleep(
            nanoseconds: 50_000_000
        )

        XCTAssertNil(weakService)
    }
}
