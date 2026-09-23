//
//  StationStorage.swift
//  MacRadio
//

import Foundation

final class StationStorage {

    private let defaults: UserDefaults
    private let key = "userStations"

    init(
        defaults: UserDefaults = .standard
    ) {
        self.defaults = defaults
    }

    func load() -> [RadioStation] {
        guard let data = defaults.data(
            forKey: key
        ) else {
            return []
        }

        do {
            return try JSONDecoder().decode(
                [RadioStation].self,
                from: data
            )
        } catch {
            defaults.removeObject(
                forKey: key
            )

            return []
        }
    }

    func save(
        _ stations: [RadioStation]
    ) {
        do {
            let data = try JSONEncoder().encode(
                stations
            )

            defaults.set(
                data,
                forKey: key
            )
        } catch {
        }
    }
}
