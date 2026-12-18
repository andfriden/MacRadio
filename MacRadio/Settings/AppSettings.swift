//
//  AppSettings.swift
//  MacRadio
//

import Foundation
import Observation

@Observable
@MainActor
final class AppSettings {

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

    private static let maxRecentStations = 3

    @ObservationIgnored private let defaults: UserDefaults

    @ObservationIgnored var onVolumeChange: (() -> Void)?
    @ObservationIgnored var onNotificationsChange: ((Bool) -> Void)?

    var lastStationID: String {
        didSet {
            let trimmed = lastStationID
                .trimmingCharacters(
                    in: .whitespacesAndNewlines
                )

            if trimmed != lastStationID {
                lastStationID = trimmed
            }

            save(
                trimmed,
                forKey: Key.lastStationID
            )
        }
    }

    var recentStationIDs: [String] {
        didSet {
            let sanitized = Self.sanitizedIDs(
                recentStationIDs,
                limit: Self.maxRecentStations
            )

            if sanitized != recentStationIDs {
                recentStationIDs = sanitized
            }

            save(
                sanitized,
                forKey: Key.recentStationIDs
            )
        }
    }

    var favoriteStationIDs: [String] {
        didSet {
            let sanitized = Self.sanitizedIDs(
                favoriteStationIDs
            )

            if sanitized != favoriteStationIDs {
                favoriteStationIDs = sanitized
            }

            save(
                sanitized,
                forKey: Key.favoriteStationIDs
            )
        }
    }

    var volume: Double {
        didSet {
            let clamped = Self.clampedVolume(volume)

            if clamped != volume {
                volume = clamped
            }

            save(
                clamped,
                forKey: Key.volume
            )

            onVolumeChange?()
        }
    }

    var isMuted: Bool {
        didSet {
            save(
                isMuted,
                forKey: Key.isMuted
            )

            onVolumeChange?()
        }
    }

    var notificationsEnabled: Bool {
        didSet {
            save(
                notificationsEnabled,
                forKey: Key.notificationsEnabled
            )

            onNotificationsChange?(notificationsEnabled)
        }
    }

    var playerLayout: PlayerLayout {
        didSet {
            save(
                playerLayout.rawValue,
                forKey: Key.playerLayout
            )
        }
    }

    var restoreLastStationOnLaunch: Bool {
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

        lastStationID = (
            defaults.string(
                forKey: Key.lastStationID
            ) ?? ""
        )
        .trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        recentStationIDs = Self.sanitizedIDs(
            defaults.stringArray(
                forKey: Key.recentStationIDs
            ) ?? [],
            limit: Self.maxRecentStations
        )

        favoriteStationIDs = Self.sanitizedIDs(
            defaults.stringArray(
                forKey: Key.favoriteStationIDs
            ) ?? []
        )

        let storedVolume = defaults.object(
            forKey: Key.volume
        ) as? Double ?? 1.0

        volume = Self.clampedVolume(storedVolume)

        isMuted = defaults.bool(
            forKey: Key.isMuted
        )

        notificationsEnabled = Self.storedBool(
            defaults: defaults,
            forKey: Key.notificationsEnabled,
            defaultValue: true
        )

        playerLayout = PlayerLayout(
            rawValue: defaults.string(
                forKey: Key.playerLayout
            ) ?? ""
        ) ?? .classic

        restoreLastStationOnLaunch = Self.storedBool(
            defaults: defaults,
            forKey: Key.restoreLastStationOnLaunch,
            defaultValue: false
        )
    }

    static func clampedVolume(
        _ value: Double
    ) -> Double {
        guard !value.isNaN else {
            return 1.0
        }

        return min(
            max(value, 0),
            1
        )
    }

    private static func storedBool(
        defaults: UserDefaults,
        forKey key: String,
        defaultValue: Bool
    ) -> Bool {
        guard defaults.object(
            forKey: key
        ) != nil else {
            return defaultValue
        }

        return defaults.bool(
            forKey: key
        )
    }

    private static func sanitizedIDs(
        _ ids: [String],
        limit: Int? = nil
    ) -> [String] {
        var seen = Set<String>()
        var result: [String] = []

        for rawID in ids {
            let id = rawID.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

            guard !id.isEmpty,
                  seen.insert(id).inserted else {
                continue
            }

            result.append(id)

            if let limit,
               result.count >= limit {
                break
            }
        }

        return result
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
