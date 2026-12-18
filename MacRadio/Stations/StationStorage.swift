//
//  StationStorage.swift
//  MacRadio
//

import Foundation

enum StationStorageError: LocalizedError {
    case decodingFailed(Error)
    case encodingFailed(Error)

    var errorDescription: String? {
        switch self {
        case .decodingFailed:
            return "Saved stations could not be loaded. A backup of the damaged data was kept."

        case .encodingFailed:
            return "Your stations could not be saved."
        }
    }
}

struct StationStorageLoadResult {
    let stations: [RadioStation]
    let skippedCount: Int
    let error: StationStorageError?
}

protocol StationStoring {
    func load() -> StationStorageLoadResult
    func save(
        _ stations: [RadioStation]
    ) -> StationStorageError?
}

final class StationStorage {

    private let defaults: UserDefaults
    private let key = "userStations"
    private let backupKey = "userStationsCorruptedBackup"
    private let lock = NSLock()

    init(
        defaults: UserDefaults = .standard
    ) {
        self.defaults = defaults
    }

    func load() -> StationStorageLoadResult {
        lock.lock()
        defer { lock.unlock() }

        guard let data = defaults.data(
            forKey: key
        ) else {
            return StationStorageLoadResult(
                stations: [],
                skippedCount: 0,
                error: nil
            )
        }

        do {
            let entries = try JSONDecoder().decode(
                [LossyStation].self,
                from: data
            )

            let decodedStations = entries.compactMap(
                \.station
            )
            let invalidEntries =
                entries.count - decodedStations.count

            let sanitized = StationValidator.sanitized(
                decodedStations
            )

            return StationStorageLoadResult(
                stations: sanitized.stations,
                skippedCount:
                    invalidEntries + sanitized.skippedCount,
                error: nil
            )
        } catch {
            defaults.set(
                data,
                forKey: backupKey
            )
            defaults.removeObject(
                forKey: key
            )

            return StationStorageLoadResult(
                stations: [],
                skippedCount: 0,
                error: .decodingFailed(error)
            )
        }
    }

    func save(
        _ stations: [RadioStation]
    ) -> StationStorageError? {
        lock.lock()
        defer { lock.unlock() }

        do {
            let data = try JSONEncoder().encode(
                stations
            )

            defaults.set(
                data,
                forKey: key
            )

            return nil
        } catch {
            return .encodingFailed(error)
        }
    }
}

extension StationStorage: StationStoring {}
