//
//  AppState.swift
//  MacRadio
//

import Foundation
import Combine

@MainActor
final class AppState: ObservableObject {

    static let shared = AppState()

    @Published var settings: AppSettings

    let player: RadioPlayer
    let stationManager: StationManager
    let artworkService: ArtworkService
    let mediaCommandService: MediaCommandService
    let notificationService: NotificationService

    private var cancellables = Set<AnyCancellable>()

    init(
        settings: AppSettings,
        artworkService: ArtworkService,
        stationManager: StationManager,
        player: RadioPlayer,
        mediaCommandService: MediaCommandService,
        notificationService: NotificationService
    ) {
        self.settings = settings
        self.artworkService = artworkService
        self.stationManager = stationManager
        self.player = player
        self.mediaCommandService = mediaCommandService
        self.notificationService = notificationService

        bindObjectChanges(
            from: player
        )

        bindObjectChanges(
            from: stationManager
        )

        bindObjectChanges(
            from: settings
        )

        bindObjectChanges(
            from: notificationService
        )

        restoreCurrentStation()

        if settings.restoreLastStationOnLaunch {
            restoreAndPlayLastStation()
        }

        mediaCommandService.start()
        notificationService.start()
    }

    convenience init() {
        let settings = AppSettings()

        let artworkService = ArtworkService()

        let stationManager = StationManager(
            settings: settings
        )

        let player = RadioPlayer(
            settings: settings,
            artworkService: artworkService
        )

        let mediaCommandService = MediaCommandService(
            player: player,
            artworkService: artworkService,
            nextStation: {
                guard let station =
                    stationManager.nextStation()
                else {
                    return
                }

                player.play(
                    station: station
                )
            },
            previousStation: {
                guard let station =
                    stationManager.previousStation()
                else {
                    return
                }

                player.play(
                    station: station
                )
            }
        )

        let notificationService = NotificationService(
            player: player,
            settings: settings
        )

        self.init(
            settings: settings,
            artworkService: artworkService,
            stationManager: stationManager,
            player: player,
            mediaCommandService: mediaCommandService,
            notificationService: notificationService
        )
    }

    private func restoreCurrentStation() {
        guard let station =
            stationManager.currentStation
        else {
            return
        }

        player.currentStation = station
    }

    private func restoreAndPlayLastStation() {
        guard let station =
            stationManager.currentStation
        else {
            return
        }

        player.play(
            station: station
        )
    }

    // AppState forwards changes from its shared services because
    // SwiftUI observes AppState, not each nested service independently.
    private func bindObjectChanges<Object: ObservableObject>(
        from object: Object
    ) {
        object.objectWillChange
            .receive(
                on: DispatchQueue.main
            )
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(
                in: &cancellables
            )
    }
}
