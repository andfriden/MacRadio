import Foundation
import Combine

@MainActor
final class StationManager: ObservableObject {

    @Published private(set) var stations: [RadioStation] = []
    @Published private(set) var currentIndex = 0
    @Published private(set) var hasSelectedStation = false

    private let loader = StationLoader()
    private let settings: AppSettings

    init(settings: AppSettings) {
        self.settings = settings
        load()
    }

    // MARK: - Loading

    func load() {
        stations = loader.load()
        restoreFavorites()
        restoreLastStation()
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

    // MARK: - Selection

    func select(_ station: RadioStation) {
        guard let index = stations.firstIndex(where: { $0.id == station.id }) else {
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
            currentIndex = (currentIndex + 1) % stations.count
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

    // MARK: - Recent Stations

    private func recordRecentStation(_ station: RadioStation) {
        let stationID = station.id.uuidString

        var recent = settings.recentStationIDs
        recent.removeAll { $0 == stationID }
        recent.insert(stationID, at: 0)

        settings.recentStationIDs = Array(recent.prefix(3))
    }

    // MARK: - Favorites

    func toggleFavorite(_ station: RadioStation) {
        guard let index = stations.firstIndex(where: { $0.id == station.id }) else {
            return
        }

        stations[index].isFavorite.toggle()
        saveFavorites()
    }

    private func restoreFavorites() {
        let favorites = Set(settings.favoriteStationIDs)

        for index in stations.indices {
            stations[index].isFavorite = favorites.contains(
                stations[index].id.uuidString
            )
        }
    }

    private func saveFavorites() {
        settings.favoriteStationIDs = stations
            .filter(\.isFavorite)
            .map { $0.id.uuidString }
    }

    // MARK: - Persistence

    private func saveLastStation() {
        guard let station = currentStation else {
            return
        }

        settings.lastStationID = station.id.uuidString
    }

    private func restoreLastStation() {
        let savedID = settings.lastStationID

        guard !savedID.isEmpty,
              let index = stations.firstIndex(
                  where: { $0.id.uuidString == savedID }
              ) else {
            hasSelectedStation = false
            return
        }

        currentIndex = index
        hasSelectedStation = true
    }
}
