//
//  AppSettings.swift
//  MacRadio
//

import Foundation
import Combine

final class AppSettings: ObservableObject {

    private enum Key {
        static let lastStationID = "lastStationID"
        static let recentStationIDs = "recentStationIDs"
        static let favoriteStationIDs = "favoriteStationIDs"
        static let volume = "volume"
        static let isMuted = "isMuted"
        static let notificationsEnabled = "notificationsEnabled"
        static let playerLayout = "playerLayout"
        static let restoreLastStationOnLaunch = "restoreLastStationOnLaunch"
    }

    private let defaults: UserDefaults

    @Published var lastStationID: String {
        didSet {
            save(
                lastStationID,
                forKey: Key.lastStationID
            )
        }
    }

    @Published var recentStationIDs: [String] {
        didSet {
            save(
                recentStationIDs,
                forKey: Key.recentStationIDs
            )
        }
    }

    @Published var favoriteStationIDs: [String] {
        didSet {
            save(
                favoriteStationIDs,
                forKey: Key.favoriteStationIDs
            )
        }
    }

    @Published var volume: Double {
        didSet {
            save(
                volume,
                forKey: Key.volume
            )
        }
    }

    @Published var isMuted: Bool {
        didSet {
            save(
                isMuted,
                forKey: Key.isMuted
            )
        }
    }

    @Published var notificationsEnabled: Bool {
        didSet {
            save(
                notificationsEnabled,
                forKey: Key.notificationsEnabled
            )
        }
    }

    @Published var playerLayout: PlayerLayout {
        didSet {
            save(
                playerLayout.rawValue,
                forKey: Key.playerLayout
            )
        }
    }

    @Published var restoreLastStationOnLaunch: Bool {
        didSet {
            save(
                restoreLastStationOnLaunch,
                forKey: Key.restoreLastStationOnLaunch
            )
        }
    }

    init(
        defaults: UserDefaults = .standard
    ) {
        self.defaults = defaults

        lastStationID = defaults.string(
            forKey: Key.lastStationID
        ) ?? ""

        recentStationIDs = defaults.stringArray(
            forKey: Key.recentStationIDs
        ) ?? []

        favoriteStationIDs = defaults.stringArray(
            forKey: Key.favoriteStationIDs
        ) ?? []

        volume = defaults.object(
            forKey: Key.volume
        ) as? Double ?? 1.0

        isMuted = defaults.bool(
            forKey: Key.isMuted
        )

        if defaults.object(
            forKey: Key.notificationsEnabled
        ) == nil {
            notificationsEnabled = true
        } else {
            notificationsEnabled = defaults.bool(
                forKey: Key.notificationsEnabled
            )
        }

        playerLayout = PlayerLayout(
            rawValue: defaults.string(
                forKey: Key.playerLayout
            ) ?? ""
        ) ?? .classic

        if defaults.object(
            forKey: Key.restoreLastStationOnLaunch
        ) == nil {
            restoreLastStationOnLaunch = false
        } else {
            restoreLastStationOnLaunch = defaults.bool(
                forKey: Key.restoreLastStationOnLaunch
            )
        }
    }

    private func save<T>(
        _ value: T,
        forKey key: String
    ) {
        defaults.set(
            value,
            forKey: key
        )
    }
}
