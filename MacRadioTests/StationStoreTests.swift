import XCTest
@testable import MacRadio

private enum StubStorageError: Error {
    case read
    case write
}

private final class StubStationStorage: StationStoring {

    var loadResult: StationStorageLoadResult
    var saveError: StationStorageError?
    private(set) var savedBatches: [[RadioStation]] = []

    init(
        loadResult: StationStorageLoadResult =
            StationStorageLoadResult(
                stations: [],
                skippedCount: 0,
                error: nil
            ),
        saveError: StationStorageError? = nil
    ) {
        self.loadResult = loadResult
        self.saveError = saveError
    }

    func load() -> StationStorageLoadResult {
        loadResult
    }

    func save(
        _ stations: [RadioStation]
    ) -> StationStorageError? {
        if let saveError {
            return saveError
        }

        savedBatches.append(stations)
        return nil
    }
}

final class StationStoreTests: XCTestCase {

    private static var testBundle: Bundle {
        Bundle(for: StationStoreTests.self)
    }

    private func writeTemporaryJSON(
        _ contents: String
    ) throws -> URL {
        let url = FileManager.default
            .temporaryDirectory
            .appendingPathComponent(
                "\(UUID().uuidString).json"
            )

        try Data(contents.utf8).write(to: url)

        return url
    }

    // MARK: - StationLoader

    func testLoaderReturnsValidStationsAndCountsSkipped() {
        let loader = StationLoader(
            bundle: Self.testBundle,
            resourceName: "mixed-stations"
        )

        let result = loader.load()

        XCTAssertNil(result.error)
        XCTAssertEqual(result.stations.count, 1)
        XCTAssertEqual(
            result.stations.first?.name,
            "Valid One"
        )
        XCTAssertEqual(result.skippedCount, 4)
    }

    func testLoaderMissingResourceReturnsError() {
        let loader = StationLoader(
            bundle: Self.testBundle,
            resourceName: "does-not-exist"
        )

        let result = loader.load()

        XCTAssertTrue(result.stations.isEmpty)
        XCTAssertEqual(result.skippedCount, 0)

        guard case .missingResource? = result.error else {
            XCTFail("Expected missingResource error")
            return
        }
    }

    func testLoaderUnreadableURLReturnsError() {
        let loader = StationLoader(
            bundle: Self.testBundle,
            resourceName: "stations"
        )

        let missingURL = FileManager.default
            .temporaryDirectory
            .appendingPathComponent(
                "\(UUID().uuidString).json"
            )

        let result = loader.load(
            from: missingURL
        )

        XCTAssertTrue(result.stations.isEmpty)
        XCTAssertEqual(result.skippedCount, 0)

        guard case .unreadable? = result.error else {
            XCTFail("Expected unreadable error")
            return
        }
    }

    func testLoaderInvalidFormatReturnsError() throws {
        let loader = StationLoader(
            bundle: Self.testBundle,
            resourceName: "stations"
        )

        let url = FileManager.default
            .temporaryDirectory
            .appendingPathComponent(
                "\(UUID().uuidString).json"
            )

        defer {
            try? FileManager.default.removeItem(
                at: url
            )
        }

        try Data(
            #"{"not":"an array"}"#.utf8
        ).write(to: url)

        let result = loader.load(
            from: url
        )

        XCTAssertTrue(result.stations.isEmpty)

        guard case .invalidFormat? = result.error else {
            XCTFail("Expected invalidFormat error")
            return
        }
    }

    func testLoaderSkipsPrimitiveAndNullEntries()
        throws {
        let loader = StationLoader(
            bundle: Self.testBundle,
            resourceName: "stations"
        )

        let url = FileManager.default
            .temporaryDirectory
            .appendingPathComponent(
                "\(UUID().uuidString).json"
            )

        defer {
            try? FileManager.default.removeItem(
                at: url
            )
        }

        let stationID = UUID()

        let json = """
        [
            123,
            "string",
            null,
            {
                "id": "\(stationID.uuidString)",
                "name": "Kept",
                "streamURL": "https://example.com/kept"
            }
        ]
        """

        try Data(json.utf8).write(to: url)

        let result = loader.load(
            from: url
        )

        XCTAssertNil(result.error)
        XCTAssertEqual(result.stations.count, 1)
        XCTAssertEqual(
            result.stations.first?.id,
            stationID
        )
        XCTAssertEqual(result.skippedCount, 3)
    }

    func testLoaderEmptyArrayReturnsNoError() throws {
        let url = try writeTemporaryJSON("[]")
        defer {
            try? FileManager.default.removeItem(
                at: url
            )
        }

        let loader = StationLoader(
            bundle: Self.testBundle,
            resourceName: "stations"
        )
        let result = loader.load(from: url)

        XCTAssertNil(result.error)
        XCTAssertTrue(result.stations.isEmpty)
        XCTAssertEqual(result.skippedCount, 0)
    }

    func testLoaderMalformedJSONReturnsInvalidFormat()
        throws {
        let url = try writeTemporaryJSON(
            #"[{"name":"Broken""#
        )
        defer {
            try? FileManager.default.removeItem(
                at: url
            )
        }

        let loader = StationLoader(
            bundle: Self.testBundle,
            resourceName: "stations"
        )
        let result = loader.load(from: url)

        XCTAssertTrue(result.stations.isEmpty)
        XCTAssertEqual(result.skippedCount, 0)

        guard case .invalidFormat? = result.error else {
            XCTFail("Expected invalidFormat error")
            return
        }
    }

    func testLoaderEmptyFileReturnsInvalidFormat()
        throws {
        let url = try writeTemporaryJSON("")
        defer {
            try? FileManager.default.removeItem(
                at: url
            )
        }

        let loader = StationLoader(
            bundle: Self.testBundle,
            resourceName: "stations"
        )
        let result = loader.load(from: url)

        XCTAssertTrue(result.stations.isEmpty)

        guard case .invalidFormat? = result.error else {
            XCTFail("Expected invalidFormat error")
            return
        }
    }

    func testLoaderSkipsEntriesWithMissingFields()
        throws {
        let validID = UUID()

        let json = """
        [
            {
                "id": "\(validID.uuidString)",
                "name": "Kept",
                "streamURL": "https://example.com/kept"
            },
            {
                "id": "\(UUID().uuidString)",
                "name": "No URL"
            },
            {
                "id": "not-a-uuid",
                "name": "Bad ID",
                "streamURL": "https://example.com/bad"
            },
            {
                "id": "\(UUID().uuidString)",
                "name": "Bad URL",
                "streamURL": "not a url"
            }
        ]
        """

        let url = try writeTemporaryJSON(json)
        defer {
            try? FileManager.default.removeItem(
                at: url
            )
        }

        let loader = StationLoader(
            bundle: Self.testBundle,
            resourceName: "stations"
        )
        let result = loader.load(from: url)

        XCTAssertNil(result.error)
        XCTAssertEqual(result.stations.count, 1)
        XCTAssertEqual(
            result.stations.first?.id,
            validID
        )
        XCTAssertEqual(result.skippedCount, 3)
    }

    func testLoaderSkipsInvalidAndDuplicateStations()
        throws {
        let idA = UUID()
        let idB = UUID()
        let idC = UUID()
        let idD = UUID()
        let idE = UUID()
        let idF = UUID()

        let json = """
        [
            {
                "id": "\(idA.uuidString)",
                "name": "Good A",
                "streamURL": "https://example.com/a"
            },
            {
                "id": "\(idA.uuidString)",
                "name": "Duplicate ID",
                "streamURL": "https://example.com/b"
            },
            {
                "id": "\(idB.uuidString)",
                "name": "Duplicate URL",
                "streamURL": "https://example.com/a"
            },
            {
                "id": "\(idC.uuidString)",
                "name": "FTP",
                "streamURL": "ftp://example.com/c"
            },
            {
                "id": "\(idD.uuidString)",
                "name": "   ",
                "streamURL": "https://example.com/d"
            },
            {
                "id": "\(idE.uuidString)",
                "name": "No Host",
                "streamURL": "https://"
            },
            {
                "id": "\(idF.uuidString)",
                "name": "Good F",
                "streamURL": "http://example.com/f"
            }
        ]
        """

        let url = try writeTemporaryJSON(json)
        defer {
            try? FileManager.default.removeItem(
                at: url
            )
        }

        let loader = StationLoader(
            bundle: Self.testBundle,
            resourceName: "stations"
        )
        let result = loader.load(from: url)

        XCTAssertNil(result.error)
        XCTAssertEqual(
            result.stations.map(\.id),
            [idA, idF]
        )
        XCTAssertEqual(result.skippedCount, 5)
    }

    func testLoaderDeallocates() {
        weak var weakLoader: StationLoader?

        autoreleasepool {
            var loader: StationLoader? =
                StationLoader(
                    bundle: Self.testBundle,
                    resourceName: "stations"
                )

            weakLoader = loader
            loader = nil
        }

        XCTAssertNil(weakLoader)
    }

    // MARK: - StationStorage

    func testStorageRoundTrip() {
        let context = TestDefaults.make()
        defer {
            TestDefaults.clean(
                context.defaults,
                suiteName: context.suiteName
            )
        }

        let station = makeTestStation(
            name: "Mine",
            streamURL: "https://example.com/mine"
        )

        let storage = StationStorage(
            defaults: context.defaults
        )

        XCTAssertNil(storage.save([station]))

        let result = storage.load()

        XCTAssertNil(result.error)
        XCTAssertEqual(result.stations, [station])
        XCTAssertEqual(result.skippedCount, 0)
    }

    func testStorageCorruptedDataCreatesBackup() {
        let context = TestDefaults.make()
        defer {
            TestDefaults.clean(
                context.defaults,
                suiteName: context.suiteName
            )
        }

        let corrupted = Data(
            "not json".utf8
        )

        context.defaults.set(
            corrupted,
            forKey: "userStations"
        )

        let storage = StationStorage(
            defaults: context.defaults
        )

        let result = storage.load()

        XCTAssertTrue(result.stations.isEmpty)

        guard case .decodingFailed? = result.error else {
            XCTFail("Expected decodingFailed error")
            return
        }

        XCTAssertNil(
            context.defaults.data(
                forKey: "userStations"
            )
        )
        XCTAssertEqual(
            context.defaults.data(
                forKey: "userStationsCorruptedBackup"
            ),
            corrupted
        )
    }

    func testStorageLossyDecodeKeepsValidEntries() {
        let context = TestDefaults.make()
        defer {
            TestDefaults.clean(
                context.defaults,
                suiteName: context.suiteName
            )
        }

        let stationID = UUID()

        let json = """
        [
            {
                "id": "\(stationID.uuidString)",
                "name": "Kept",
                "streamURL": "https://example.com/kept"
            },
            {
                "broken": true
            }
        ]
        """

        context.defaults.set(
            Data(json.utf8),
            forKey: "userStations"
        )

        let storage = StationStorage(
            defaults: context.defaults
        )

        let result = storage.load()

        XCTAssertNil(result.error)
        XCTAssertEqual(result.stations.count, 1)
        XCTAssertEqual(
            result.stations.first?.id,
            stationID
        )
        XCTAssertEqual(result.skippedCount, 1)
    }

    func testStorageLoadsEmptyArray() {
        let context = TestDefaults.make()
        defer {
            TestDefaults.clean(
                context.defaults,
                suiteName: context.suiteName
            )
        }

        let storage = StationStorage(
            defaults: context.defaults
        )

        XCTAssertNil(storage.save([]))

        let result = storage.load()

        XCTAssertNil(result.error)
        XCTAssertTrue(result.stations.isEmpty)
        XCTAssertEqual(result.skippedCount, 0)
    }

    func testStorageSanitizesInvalidStoredStations() {
        let context = TestDefaults.make()
        defer {
            TestDefaults.clean(
                context.defaults,
                suiteName: context.suiteName
            )
        }

        let good = makeTestStation(
            name: "Good",
            streamURL: "https://example.com/good"
        )
        let duplicateURL = makeTestStation(
            name: "Duplicate",
            streamURL: "https://example.com/good"
        )
        let blankName = makeTestStation(
            name: "   ",
            streamURL: "https://example.com/blank"
        )
        let ftp = makeTestStation(
            name: "FTP",
            streamURL: "ftp://example.com/ftp"
        )

        let storage = StationStorage(
            defaults: context.defaults
        )

        XCTAssertNil(
            storage.save([
                good,
                duplicateURL,
                blankName,
                ftp
            ])
        )

        let result = storage.load()

        XCTAssertNil(result.error)
        XCTAssertEqual(result.stations, [good])
        XCTAssertEqual(result.skippedCount, 3)
    }

    func testStorageErrorDescriptions() {
        XCTAssertEqual(
            StationStorageError
                .decodingFailed(StubStorageError.read)
                .errorDescription,
            "Saved stations could not be loaded. A backup of the damaged data was kept."
        )
        XCTAssertEqual(
            StationStorageError
                .encodingFailed(StubStorageError.write)
                .errorDescription,
            "Your stations could not be saved."
        )
    }

    func testStorageConcurrentAccess() {
        let context = TestDefaults.make()
        defer {
            TestDefaults.clean(
                context.defaults,
                suiteName: context.suiteName
            )
        }

        let storage = StationStorage(
            defaults: context.defaults
        )
        let failureLock = NSLock()
        var failures: [String] = []

        func recordFailure(_ message: String) {
            failureLock.lock()
            failures.append(message)
            failureLock.unlock()
        }

        DispatchQueue.concurrentPerform(
            iterations: 50
        ) { index in
            let station = makeTestStation(
                name: "Station \(index)",
                streamURL: "https://example.com/\(index)"
            )

            if let error = storage.save([station]) {
                recordFailure(
                    "save failed: \(error)"
                )
            }

            let result = storage.load()

            if let error = result.error {
                recordFailure(
                    "load failed: \(error)"
                )
            } else if result.stations.count != 1
                        || result.skippedCount != 0 {
                recordFailure(
                    "unexpected load result: \(result.stations.count) stations, \(result.skippedCount) skipped"
                )
            }
        }

        XCTAssertTrue(
            failures.isEmpty,
            "\(failures)"
        )

        let finalResult = storage.load()

        XCTAssertNil(finalResult.error)
        XCTAssertEqual(finalResult.stations.count, 1)
    }

    // MARK: - StationManager

    @MainActor
    private func makeManager(
        loaderResource: String = "stations"
    ) -> (
        manager: StationManager,
        settings: AppSettings,
        storage: StationStorage
    ) {
        let settingsContext = TestDefaults.make()
        let storageContext = TestDefaults.make()

        addTeardownBlock {
            TestDefaults.clean(
                settingsContext.defaults,
                suiteName: settingsContext.suiteName
            )
            TestDefaults.clean(
                storageContext.defaults,
                suiteName: storageContext.suiteName
            )
        }

        let settings = AppSettings(
            defaults: settingsContext.defaults
        )
        let storage = StationStorage(
            defaults: storageContext.defaults
        )
        let loader = StationLoader(
            bundle: Self.testBundle,
            resourceName: loaderResource
        )

        let manager = StationManager(
            settings: settings,
            loader: loader,
            storage: storage
        )

        return (manager, settings, storage)
    }

    @MainActor
    private func makeStubManager(
        with storage: StubStationStorage,
        loaderResource: String = "stations"
    ) -> (
        manager: StationManager,
        settings: AppSettings
    ) {
        let settingsContext = TestDefaults.make()

        addTeardownBlock {
            TestDefaults.clean(
                settingsContext.defaults,
                suiteName: settingsContext.suiteName
            )
        }

        let settings = AppSettings(
            defaults: settingsContext.defaults
        )
        let loader = StationLoader(
            bundle: Self.testBundle,
            resourceName: loaderResource
        )

        let manager = StationManager(
            settings: settings,
            loader: loader,
            storage: storage
        )

        return (manager, settings)
    }

    @MainActor
    func testManagerLoadsBundledStations() {
        let context = makeManager()

        XCTAssertEqual(
            context.manager.stations.count,
            1
        )
        XCTAssertEqual(
            context.manager.stations.first?.name,
            "Valid One"
        )
        XCTAssertTrue(
            context.manager.userStations.isEmpty
        )
        XCTAssertNil(context.manager.errorMessage)
    }

    @MainActor
    func testManagerReportsSkippedBundledEntries() {
        let context = makeManager(
            loaderResource: "mixed-stations"
        )

        XCTAssertEqual(
            context.manager.stations.count,
            1
        )
        XCTAssertTrue(
            context.manager.errorMessage?
                .contains(
                    "Skipped 4 invalid entries"
                ) == true
        )
    }

    @MainActor
    func testAddStationRejectsDuplicates() {
        let context = makeManager()

        let duplicateURL = makeTestStation(
            name: "Other",
            streamURL: "https://example.com/stream1"
        )
        XCTAssertEqual(
            context.manager.addStation(
                duplicateURL
            ),
            .duplicateURL
        )

        let duplicateName = makeTestStation(
            name: "Valid One",
            streamURL: "https://example.com/other"
        )
        XCTAssertEqual(
            context.manager.addStation(
                duplicateName
            ),
            .duplicateName
        )

        let unique = makeTestStation(
            name: "Mine",
            streamURL: "https://example.com/mine"
        )
        XCTAssertNil(
            context.manager.addStation(unique)
        )

        XCTAssertEqual(
            context.manager.userStations.count,
            1
        )
        XCTAssertEqual(
            context.manager.stations.count,
            2
        )
        XCTAssertEqual(
            context.storage.load().stations.count,
            1
        )
    }

    @MainActor
    func testUpdateAndDeletePersist() {
        let context = makeManager()

        let added = makeTestStation(
            name: "Mine",
            streamURL: "https://example.com/mine"
        )
        XCTAssertNil(
            context.manager.addStation(added)
        )

        let edited = RadioStation(
            id: added.id,
            name: "Mine Edited",
            streamURL: URL(
                string: "https://example.com/mine2"
            )!
        )

        XCTAssertNil(
            context.manager.updateStation(edited)
        )

        XCTAssertEqual(
            context.storage.load()
                .stations
                .first {
                    $0.id == added.id
                }?
                .name,
            "Mine Edited"
        )

        XCTAssertNil(
            context.manager.deleteStation(edited)
        )
        XCTAssertTrue(
            context.manager.userStations.isEmpty
        )
        XCTAssertTrue(
            context.storage.load().stations.isEmpty
        )
    }

    @MainActor
    func testToggleFavoritePersistsForUserStation() {
        let context = makeManager()

        let station = makeTestStation(
            name: "Mine",
            streamURL: "https://example.com/mine"
        )
        XCTAssertNil(
            context.manager.addStation(station)
        )

        context.manager.toggleFavorite(station)

        XCTAssertEqual(
            context.storage.load()
                .stations
                .first {
                    $0.id == station.id
                }?
                .isFavorite,
            true
        )
        XCTAssertTrue(
            context.settings.favoriteStationIDs
                .contains(station.id.uuidString)
        )

        context.manager.toggleFavorite(station)

        XCTAssertEqual(
            context.storage.load()
                .stations
                .first {
                    $0.id == station.id
                }?
                .isFavorite,
            false
        )
    }

    @MainActor
    func testDeleteBuiltInStationRejected() {
        let context = makeManager()

        guard let station =
            context.manager.stations.first else {
            XCTFail("Expected bundled station")
            return
        }

        XCTAssertEqual(
            context.manager.deleteStation(station),
            .notUserStation
        )
        XCTAssertNotNil(context.manager.errorMessage)
    }

    @MainActor
    func testManagerReportsCorruptedStorage() {
        let settingsContext = TestDefaults.make()
        let storageContext = TestDefaults.make()

        addTeardownBlock {
            TestDefaults.clean(
                settingsContext.defaults,
                suiteName: settingsContext.suiteName
            )
            TestDefaults.clean(
                storageContext.defaults,
                suiteName: storageContext.suiteName
            )
        }

        let corrupted = Data(
            "not json".utf8
        )

        storageContext.defaults.set(
            corrupted,
            forKey: "userStations"
        )

        let settings = AppSettings(
            defaults: settingsContext.defaults
        )
        let storage = StationStorage(
            defaults: storageContext.defaults
        )
        let loader = StationLoader(
            bundle: Self.testBundle,
            resourceName: "stations"
        )

        let manager = StationManager(
            settings: settings,
            loader: loader,
            storage: storage
        )

        XCTAssertEqual(manager.stations.count, 1)
        XCTAssertTrue(
            manager.errorMessage?
                .contains(
                    "Saved stations could not be loaded"
                ) == true
        )
        XCTAssertEqual(
            storageContext.defaults.data(
                forKey: "userStationsCorruptedBackup"
            ),
            corrupted
        )
    }

    // MARK: - UI Error States

    @MainActor
    func testClearErrorClearsLoadWarning() {
        let context = makeManager(
            loaderResource: "mixed-stations"
        )

        XCTAssertNotNil(
            context.manager.errorMessage
        )

        context.manager.clearError()

        XCTAssertNil(context.manager.errorMessage)
    }

    @MainActor
    func testManagerReportsLoadErrorFromStorage() {
        let storage = StubStationStorage(
            loadResult: StationStorageLoadResult(
                stations: [],
                skippedCount: 0,
                error: .decodingFailed(
                    StubStorageError.read
                )
            )
        )

        let context = makeStubManager(
            with: storage
        )

        XCTAssertEqual(
            context.manager.errorMessage,
            "Saved stations could not be loaded. A backup of the damaged data was kept."
        )
        XCTAssertEqual(
            context.manager.stations.count,
            1
        )
    }

    @MainActor
    func testAddRollsBackOnSaveFailure() {
        let storage = StubStationStorage()
        storage.saveError = .encodingFailed(
            StubStorageError.write
        )

        let context = makeStubManager(
            with: storage
        )

        let beforeStations =
            context.manager.stations

        let station = makeTestStation(
            name: "Mine",
            streamURL: "https://example.com/mine"
        )

        let error = context.manager.addStation(
            station
        )

        XCTAssertEqual(
            error,
            .saveFailed(
                "Your stations could not be saved."
            )
        )
        XCTAssertTrue(
            context.manager.userStations.isEmpty
        )
        XCTAssertEqual(
            context.manager.stations,
            beforeStations
        )
    }

    @MainActor
    func testUpdateRollsBackOnSaveFailure() {
        let storage = StubStationStorage()
        let context = makeStubManager(
            with: storage
        )

        let station = makeTestStation(
            name: "Mine",
            streamURL: "https://example.com/mine"
        )
        XCTAssertNil(
            context.manager.addStation(station)
        )

        storage.saveError = .encodingFailed(
            StubStorageError.write
        )

        let edited = RadioStation(
            id: station.id,
            name: "Mine Edited",
            streamURL: URL(
                string: "https://example.com/mine2"
            )!
        )

        let error = context.manager.updateStation(
            edited
        )

        XCTAssertEqual(
            error,
            .saveFailed(
                "Your stations could not be saved."
            )
        )
        XCTAssertEqual(
            context.manager.userStations.first?.name,
            "Mine"
        )
        XCTAssertEqual(
            context.manager.stations.first {
                $0.id == station.id
            }?.name,
            "Mine"
        )
    }

    @MainActor
    func testDeleteFailureSetsErrorAndRollsBack() {
        let storage = StubStationStorage()
        let context = makeStubManager(
            with: storage
        )

        let station = makeTestStation(
            name: "Mine",
            streamURL: "https://example.com/mine"
        )
        XCTAssertNil(
            context.manager.addStation(station)
        )

        storage.saveError = .encodingFailed(
            StubStorageError.write
        )

        let error = context.manager.deleteStation(
            station
        )

        XCTAssertEqual(
            error,
            .saveFailed(
                "Your stations could not be saved."
            )
        )
        XCTAssertEqual(
            context.manager.errorMessage,
            "Your stations could not be saved."
        )
        XCTAssertEqual(
            context.manager.userStations.count,
            1
        )
    }

    @MainActor
    func testToggleFavoriteRollsBackOnSaveFailure() {
        let storage = StubStationStorage()
        let context = makeStubManager(
            with: storage
        )

        let station = makeTestStation(
            name: "Mine",
            streamURL: "https://example.com/mine"
        )
        XCTAssertNil(
            context.manager.addStation(station)
        )

        storage.saveError = .encodingFailed(
            StubStorageError.write
        )

        context.manager.toggleFavorite(station)

        XCTAssertEqual(
            context.manager.stations.first {
                $0.id == station.id
            }?.isFavorite,
            false
        )
        XCTAssertEqual(
            context.manager.userStations.first {
                $0.id == station.id
            }?.isFavorite,
            false
        )
        XCTAssertEqual(
            context.manager.errorMessage,
            "Your stations could not be saved."
        )
        XCTAssertFalse(
            context.settings.favoriteStationIDs
                .contains(station.id.uuidString)
        )
    }

    @MainActor
    func testManagerRemovesSavedStationsConflictingWithBundled() {
        let conflictingID = RadioStation(
            id: UUID(
                uuidString:
                    "11111111-1111-1111-1111-111111111111"
            )!,
            name: "Conflict ID",
            streamURL: URL(
                string: "https://example.com/other"
            )!
        )

        let conflictingURL = makeTestStation(
            name: "Conflict URL",
            streamURL: "https://example.com/stream1"
        )

        let storage = StubStationStorage(
            loadResult: StationStorageLoadResult(
                stations: [
                    conflictingID,
                    conflictingURL
                ],
                skippedCount: 0,
                error: nil
            )
        )

        let context = makeStubManager(
            with: storage
        )

        XCTAssertEqual(
            context.manager.stations.count,
            1
        )
        XCTAssertTrue(
            context.manager.userStations.isEmpty
        )
        XCTAssertTrue(
            context.manager.errorMessage?
                .contains(
                    "Removed 2 saved stations conflicting with built-in stations."
                ) == true
        )
        XCTAssertEqual(
            storage.savedBatches.last?.isEmpty,
            true
        )
    }

    @MainActor
    func testDeletingStationBeforeCurrentPreservesSelection() {
        let storage = StubStationStorage()
        let context = makeStubManager(
            with: storage
        )

        let first = makeTestStation(
            name: "Mine 1",
            streamURL: "https://example.com/mine1"
        )
        let second = makeTestStation(
            name: "Mine 2",
            streamURL: "https://example.com/mine2"
        )

        XCTAssertNil(
            context.manager.addStation(first)
        )
        XCTAssertNil(
            context.manager.addStation(second)
        )

        context.manager.select(second)

        XCTAssertEqual(
            context.manager.currentStation?.id,
            second.id
        )
        XCTAssertEqual(
            context.manager.currentIndex,
            2
        )

        XCTAssertNil(
            context.manager.deleteStation(first)
        )

        XCTAssertEqual(
            context.manager.currentStation?.id,
            second.id
        )
        XCTAssertEqual(
            context.manager.currentIndex,
            1
        )
        XCTAssertEqual(
            context.settings.lastStationID,
            second.id.uuidString
        )
    }

    func testStorageDeallocates() {
        weak var weakStorage: StationStorage?

        let context = TestDefaults.make()
        defer {
            TestDefaults.clean(
                context.defaults,
                suiteName: context.suiteName
            )
        }

        autoreleasepool {
            var storage: StationStorage? =
                StationStorage(
                    defaults: context.defaults
                )

            weakStorage = storage
            storage = nil
        }

        XCTAssertNil(weakStorage)
    }

    @MainActor
    func testStationManagerDeallocates() {
        weak var weakManager: StationManager?

        let settingsContext = TestDefaults.make()
        defer {
            TestDefaults.clean(
                settingsContext.defaults,
                suiteName: settingsContext.suiteName
            )
        }

        let storage = StubStationStorage()

        autoreleasepool {
            let settings = AppSettings(
                defaults: settingsContext.defaults
            )
            let loader = StationLoader(
                bundle: Self.testBundle,
                resourceName: "stations"
            )

            var manager: StationManager? =
                StationManager(
                    settings: settings,
                    loader: loader,
                    storage: storage
                )

            weakManager = manager
            manager = nil
        }

        XCTAssertNil(weakManager)
    }
}

final class StationInputValidatorTests: XCTestCase {

    func testValidHTTPAndHTTPSURLs() {
        XCTAssertEqual(
            StationInputValidator.validURL(
                from: "https://example.com/stream"
            )?.absoluteString,
            "https://example.com/stream"
        )
        XCTAssertEqual(
            StationInputValidator.validURL(
                from: " http://example.com/live "
            )?.absoluteString,
            "http://example.com/live"
        )
    }

    func testInvalidURLsRejected() {
        let invalidURLs = [
            "",
            "   ",
            "not a url",
            "ftp://example.com/stream",
            "file:///tmp/stream",
            "https://",
            "http://"
        ]

        for value in invalidURLs {
            XCTAssertNil(
                StationInputValidator.validURL(
                    from: value
                ),
                "Expected nil for \(value)"
            )
        }
    }

    func testOptionalURLEmptyIsNil() {
        let result = StationInputValidator.optionalURL(
            from: "   ",
            invalidError: .invalidWebsiteURL
        )

        guard case .success(let url) = result else {
            XCTFail("Expected success")
            return
        }

        XCTAssertNil(url)
    }

    func testCanSaveRequiresNameAndValidStreamURL() {
        XCTAssertFalse(
            StationInputValidator.canSave(
                name: "   ",
                streamURL: "https://example.com/live"
            )
        )
        XCTAssertFalse(
            StationInputValidator.canSave(
                name: "Station",
                streamURL: "ftp://example.com/live"
            )
        )
        XCTAssertTrue(
            StationInputValidator.canSave(
                name: "  Station  ",
                streamURL: " https://example.com/live "
            )
        )
    }

    func testOptionalURLValidationErrors() {
        let websiteResult =
            StationInputValidator.optionalURL(
                from: "not a url",
                invalidError: .invalidWebsiteURL
            )

        guard case .failure(
            let websiteError
        ) = websiteResult else {
            XCTFail("Expected website validation error")
            return
        }

        XCTAssertEqual(
            websiteError,
            .invalidWebsiteURL
        )
        XCTAssertEqual(
            websiteError.errorDescription,
            "Enter a valid HTTP or HTTPS Website URL."
        )

        let logoResult =
            StationInputValidator.optionalURL(
                from: "ftp://example.com/logo.png",
                invalidError: .invalidLogoURL
            )

        guard case .failure(
            let logoError
        ) = logoResult else {
            XCTFail("Expected logo validation error")
            return
        }

        XCTAssertEqual(
            logoError,
            .invalidLogoURL
        )
        XCTAssertEqual(
            logoError.errorDescription,
            "Enter a valid HTTP or HTTPS Logo URL."
        )
    }
}

final class StationSearchFilterTests: XCTestCase {

    private let station = RadioStation(
        name: "Radio Record",
        genre: "Dance",
        streamURL: URL(
            string: "https://example.com/stream"
        )!,
        tags: ["house", "russian"]
    )

    func testEmptyQueryMatchesAll() {
        XCTAssertTrue(
            StationSearchFilter.matches(
                station,
                query: ""
            )
        )
        XCTAssertTrue(
            StationSearchFilter.matches(
                station,
                query: "   "
            )
        )
    }

    func testMatchesNameCaseInsensitive() {
        XCTAssertTrue(
            StationSearchFilter.matches(
                station,
                query: "record"
            )
        )
        XCTAssertTrue(
            StationSearchFilter.matches(
                station,
                query: "RADIO"
            )
        )
    }

    func testMatchesGenreAndTags() {
        XCTAssertTrue(
            StationSearchFilter.matches(
                station,
                query: "dance"
            )
        )
        XCTAssertTrue(
            StationSearchFilter.matches(
                station,
                query: "house"
            )
        )
        XCTAssertTrue(
            StationSearchFilter.matches(
                station,
                query: "RUS"
            )
        )
    }

    func testNoMatchReturnsFalse() {
        XCTAssertFalse(
            StationSearchFilter.matches(
                station,
                query: "jazz"
            )
        )
    }

    func testStationWithoutGenreOrTags() {
        let bare = makeTestStation(
            name: "Bare"
        )

        XCTAssertTrue(
            StationSearchFilter.matches(
                bare,
                query: "bare"
            )
        )
        XCTAssertFalse(
            StationSearchFilter.matches(
                bare,
                query: "dance"
            )
        )
    }

    func testQueryWithSurroundingWhitespaceMatches() {
        XCTAssertTrue(
            StationSearchFilter.matches(
                station,
                query: "  record  "
            )
        )
        XCTAssertTrue(
            StationSearchFilter.matches(
                station,
                query: "\n\tdance\t\n"
            )
        )
    }

    func testMatchesCyrillicCaseInsensitive() {
        let cyrillic = RadioStation(
            name: "Европа Плюс",
            genre: "Поп",
            streamURL: URL(
                string: "https://example.com/cyrillic"
            )!,
            tags: ["русская музыка"]
        )

        XCTAssertTrue(
            StationSearchFilter.matches(
                cyrillic,
                query: "ЕВРОПА"
            )
        )
        XCTAssertTrue(
            StationSearchFilter.matches(
                cyrillic,
                query: "поп"
            )
        )
        XCTAssertTrue(
            StationSearchFilter.matches(
                cyrillic,
                query: "РУССКАЯ"
            )
        )
        XCTAssertFalse(
            StationSearchFilter.matches(
                cyrillic,
                query: "рок"
            )
        )
    }

    func testEmptyGenreAndTagsDoNotMatch() {
        let stationWithEmptyFields = RadioStation(
            name: "Quiet",
            genre: "",
            streamURL: URL(
                string: "https://example.com/quiet"
            )!,
            tags: []
        )

        XCTAssertTrue(
            StationSearchFilter.matches(
                stationWithEmptyFields,
                query: "quiet"
            )
        )
        XCTAssertFalse(
            StationSearchFilter.matches(
                stationWithEmptyFields,
                query: "dance"
            )
        )
        XCTAssertTrue(
            StationSearchFilter.matches(
                stationWithEmptyFields,
                query: ""
            )
        )
    }

    func testQueryDoesNotMatchStreamURL() {
        XCTAssertFalse(
            StationSearchFilter.matches(
                station,
                query: "example.com"
            )
        )
    }

    func testTagWithSeparatorMatchesPartial() {
        let tagged = RadioStation(
            name: "Late Night",
            streamURL: URL(
                string: "https://example.com/late"
            )!,
            tags: ["lo-fi beats", "chillout"]
        )

        XCTAssertTrue(
            StationSearchFilter.matches(
                tagged,
                query: "LO-FI"
            )
        )
        XCTAssertTrue(
            StationSearchFilter.matches(
                tagged,
                query: "chill"
            )
        )
    }
}
