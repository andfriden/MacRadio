//
//  StationManager.swift
//  MacRadio
//

import Foundation
import Combine

enum StationMutationError: LocalizedError, Equatable {
    case duplicateURL
    case duplicateName
    case duplicateStation
    case notUserStation
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .duplicateURL:
            return "A station with this stream URL already exists."

        case .duplicateName:
            return "A station with this name already exists."

        case .duplicateStation:
            return "This station already exists."

        case .notUserStation:
            return "This station cannot be edited."

        case .saveFailed(let message):
            return message
        }
    }
}

@MainActor
final class StationManager: ObservableObject {

    @Published private(set) var stations: [RadioStation] = []
    @Published private(set) var userStations: [RadioStation] = []
    @Published private(set) var errorMessage: String?

    @Published private(set) var currentIndex = 0
    @Published private(set) var hasSelectedStation = false

    private let loader: StationLoader
    private let storage: any StationStoring
    private let settings: AppSettings

    init(
        settings: AppSettings,
        loader: StationLoader? = nil,
        storage: (any StationStoring)? = nil
    ) {
        self.settings = settings
        self.loader = loader ?? StationLoader()
        self.storage = storage ?? StationStorage()

        load()
    }

    // MARK: - Loading

    func load() {
        let bundledResult = loader.load()
        let savedResult = storage.load()

        let bundledStations = bundledResult.stations
        let bundledIDs = Set(
            bundledStations.map(\.id)
        )
        let bundledURLs = Set(
            bundledStations.map {
                $0.streamURL.absoluteString
            }
        )

        var conflictingCount = 0

        let savedUserStations =
            savedResult.stations.filter { station in
                let conflicts =
                    bundledIDs.contains(station.id)
                    || bundledURLs.contains(
                        station.streamURL.absoluteString
                    )

                if conflicts {
                    conflictingCount += 1
                }

                return !conflicts
            }

        userStations = savedUserStations
        stations = bundledStations + savedUserStations

        restoreFavorites()
        restoreLastStation()

        var messages: [String] = []

        if let error = bundledResult.error {
            messages.append(
                "Built-in stations: \(error.localizedDescription)"
            )
        }

        if bundledResult.skippedCount > 0 {
            messages.append(
                "Skipped \(bundledResult.skippedCount) invalid entries in the built-in station list."
            )
        }

        if let error = savedResult.error {
            messages.append(
                error.localizedDescription
            )
        }

        if savedResult.skippedCount > 0 {
            messages.append(
                "Skipped \(savedResult.skippedCount) invalid saved station entries."
            )
        }

        if conflictingCount > 0 {
            messages.append(
                "Removed \(conflictingCount) saved station\(conflictingCount == 1 ? "" : "s") conflicting with built-in stations."
            )
        }

        if savedResult.skippedCount > 0
            || conflictingCount > 0 {
            if let saveError = storage.save(
                userStations
            ) {
                messages.append(
                    saveError.localizedDescription
                )
            }
        }

        errorMessage = messages.isEmpty
            ? nil
            : messages.joined(
                separator: "\n"
            )
    }

    func clearError() {
        errorMessage = nil
    }

    // MARK: - Current Station

    var currentStation: RadioStation? {
        guard hasSelectedStation,
              stations.indices.contains(currentIndex) else {
            return nil
        }

        return stations[currentIndex]
    }

    var recentStations: [RadioStation] {
        settings.recentStationIDs.compactMap { id in
            stations.first { station in
                station.id.uuidString == id
            }
        }
    }

    var favoriteStations: [RadioStation] {
        stations.filter(\.isFavorite)
    }

    func isUserStation(
        _ station: RadioStation
    ) -> Bool {
        userStations.contains {
            $0.id == station.id
        }
    }

    // MARK: - Selection

    func select(
        _ station: RadioStation
    ) {
        guard let index = stations.firstIndex(
            where: { $0.id == station.id }
        ) else {
            return
        }

        currentIndex = index
        hasSelectedStation = true

        saveLastStation()
        recordRecentStation(station)
    }

    // MARK: - Navigation

    func nextStation() -> RadioStation? {
        guard !stations.isEmpty else {
            return nil
        }

        if hasSelectedStation {
            currentIndex =
                (currentIndex + 1) % stations.count
        } else {
            currentIndex = 0
            hasSelectedStation = true
        }

        return updateSelection()
    }

    func previousStation() -> RadioStation? {
        guard !stations.isEmpty else {
            return nil
        }

        if hasSelectedStation {
            currentIndex = currentIndex == 0
                ? stations.count - 1
                : currentIndex - 1
        } else {
            currentIndex = stations.count - 1
            hasSelectedStation = true
        }

        return updateSelection()
    }

    private func updateSelection() -> RadioStation? {
        guard let station = currentStation else {
            return nil
        }

        saveLastStation()
        recordRecentStation(station)

        return station
    }

    // MARK: - User Stations

    func addStation(
        _ station: RadioStation
    ) -> StationMutationError? {
        if stations.contains(
            where: { $0.id == station.id }
        ) {
            return .duplicateStation
        }

        if stations.contains(
            where: { $0.streamURL == station.streamURL }
        ) {
            return .duplicateURL
        }

        if hasStation(
            named: station.name,
            excluding: nil
        ) {
            return .duplicateName
        }

        userStations.append(station)
        stations.append(station)

        if let saveError = storage.save(
            userStations
        ) {
            userStations.removeLast()
            stations.removeLast()

            return .saveFailed(
                saveError.localizedDescription
            )
        }

        return nil
    }

    func updateStation(
        _ station: RadioStation
    ) -> StationMutationError? {
        guard let userIndex = userStations.firstIndex(
            where: { $0.id == station.id }
        ) else {
            return .notUserStation
        }

        guard let stationIndex = stations.firstIndex(
            where: { $0.id == station.id }
        ) else {
            return .notUserStation
        }

        if stations.contains(
            where: {
                $0.id != station.id
                    && $0.streamURL == station.streamURL
            }
        ) {
            return .duplicateURL
        }

        if hasStation(
            named: station.name,
            excluding: station.id
        ) {
            return .duplicateName
        }

        let currentFavorite =
            stations[stationIndex].isFavorite

        var updatedStation = station
        updatedStation.isFavorite = currentFavorite

        let previousUserStation =
            userStations[userIndex]
        let previousStation =
            stations[stationIndex]

        userStations[userIndex] = updatedStation
        stations[stationIndex] = updatedStation

        if let saveError = storage.save(
            userStations
        ) {
            userStations[userIndex] =
                previousUserStation
            stations[stationIndex] =
                previousStation

            return .saveFailed(
                saveError.localizedDescription
            )
        }

        saveFavorites()

        return nil
    }

    func deleteStation(
        _ station: RadioStation
    ) -> StationMutationError? {
        guard let userIndex = userStations.firstIndex(
            where: { $0.id == station.id }
        ) else {
            let error = StationMutationError.notUserStation
            errorMessage = error.localizedDescription
            return error
        }

        guard let stationIndex = stations.firstIndex(
            where: { $0.id == station.id }
        ) else {
            let error = StationMutationError.notUserStation
            errorMessage = error.localizedDescription
            return error
        }

        let updatedUserStations = userStations.filter {
            $0.id != station.id
        }

        if let saveError = storage.save(
            updatedUserStations
        ) {
            let error = StationMutationError.saveFailed(
                saveError.localizedDescription
            )
            errorMessage = error.localizedDescription
            return error
        }

        let wasCurrentStation =
            currentStation?.id == station.id

        userStations.remove(
            at: userIndex
        )

        stations.remove(
            at: stationIndex
        )

        removeFromRecent(station)
        removeFromFavorites(station)

        if wasCurrentStation {
            hasSelectedStation = false
            currentIndex = 0
            settings.lastStationID = ""
        } else if stationIndex < currentIndex {
            currentIndex -= 1
        } else if currentIndex >= stations.count {
            currentIndex = max(
                0,
                stations.count - 1
            )
        }

        return nil
    }

    private func hasStation(
        named name: String,
        excluding stationID: UUID?
    ) -> Bool {
        let normalizedName = name
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            .lowercased()

        return stations.contains { existing in
            guard existing.id != stationID else {
                return false
            }

            return existing.name
                .trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                .lowercased() == normalizedName
        }
    }

    // MARK: - Recent Stations

    private func recordRecentStation(
        _ station: RadioStation
    ) {
        let stationID =
            station.id.uuidString

        var recent =
            settings.recentStationIDs

        recent.removeAll {
            $0 == stationID
        }

        recent.insert(
            stationID,
            at: 0
        )

        settings.recentStationIDs =
            Array(recent.prefix(3))
    }

    private func removeFromRecent(
        _ station: RadioStation
    ) {
        let stationID =
            station.id.uuidString

        settings.recentStationIDs.removeAll {
            $0 == stationID
        }
    }

    // MARK: - Favorites

    func toggleFavorite(
        _ station: RadioStation
    ) {
        guard let index = stations.firstIndex(
            where: { $0.id == station.id }
        ) else {
            errorMessage =
                "This station is no longer available."
            return
        }

        stations[index].isFavorite.toggle()

        if let userIndex = userStations.firstIndex(
            where: { $0.id == station.id }
        ) {
            userStations[userIndex].isFavorite =
                stations[index].isFavorite

            if let saveError = storage.save(
                userStations
            ) {
                stations[index].isFavorite.toggle()
                userStations[userIndex].isFavorite =
                    stations[index].isFavorite

                errorMessage =
                    saveError.localizedDescription
                return
            }
        }

        saveFavorites()
    }

    private func restoreFavorites() {
        let favorites =
            Set(settings.favoriteStationIDs)

        for index in stations.indices {
            stations[index].isFavorite =
                favorites.contains(
                    stations[index].id.uuidString
                )
        }

        for index in userStations.indices {
            userStations[index].isFavorite =
                favorites.contains(
                    userStations[index].id.uuidString
                )
        }
    }

    private func saveFavorites() {
        settings.favoriteStationIDs =
            stations
                .filter(\.isFavorite)
                .map {
                    $0.id.uuidString
                }
    }

    private func removeFromFavorites(
        _ station: RadioStation
    ) {
        let stationID =
            station.id.uuidString

        settings.favoriteStationIDs.removeAll {
            $0 == stationID
        }
    }

    // MARK: - Persistence

    private func saveLastStation() {
        guard let station = currentStation else {
            return
        }

        settings.lastStationID =
            station.id.uuidString
    }

    private func restoreLastStation() {
        let savedID =
            settings.lastStationID

        guard !savedID.isEmpty,
              let index = stations.firstIndex(
                  where: {
                      $0.id.uuidString == savedID
                  }
              ) else {
            hasSelectedStation = false
            return
        }

        currentIndex = index
        hasSelectedStation = true
    }
}
