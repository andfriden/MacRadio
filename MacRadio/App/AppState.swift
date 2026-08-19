//
//  AppState.swift
//  MacRadio
//

import Foundation
import Combine

final class AppState: ObservableObject {
    static let shared = AppState()

    @Published var settings: AppSettings
    @Published var player: RadioPlayer
    @Published var stationManager: StationManager
    @Published var artworkService: ArtworkService

    let mediaCommandService: MediaCommandService
    let notificationService: NotificationService

    private var cancellables = Set<AnyCancellable>()

    private init() {
        let settings = AppSettings()
        let artworkService = ArtworkService()
        let stationManager = StationManager(
            settings: settings
        )

        let player = RadioPlayer(
            settings: settings,
            artworkService: artworkService
        )

        self.settings = settings
        self.artworkService = artworkService
        self.stationManager = stationManager
        self.player = player

        self.mediaCommandService = MediaCommandService(
            player: player,
            artworkService: artworkService,
            nextStation: { [weak player, weak stationManager] in
                guard
                    let player,
                    let stationManager,
                    let station = stationManager.nextStation()
                else {
                    return
                }

                player.play(station: station)
            },
            previousStation: { [weak player, weak stationManager] in
                guard
                    let player,
                    let stationManager,
                    let station = stationManager.previousStation()
                else {
                    return
                }

                player.play(station: station)
            }
        )

        self.notificationService = NotificationService(
            player: player,
            settings: settings
        )

        // Forward changes from shared services so views observing AppState
        // update when player, station manager, or settings change.
        bindObjectChanges(from: player)
        bindObjectChanges(from: stationManager)
        bindObjectChanges(from: settings)

        if let station = stationManager.currentStation {
            player.currentStation = station
        }

        mediaCommandService.start()
        notificationService.start()

        print(
            "Stations loaded:",
            stationManager.stations.count
        )
    }

    private func bindObjectChanges<Object: ObservableObject>(
        from object: Object
    ) {
        object.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(
                in: &cancellables
            )
    }
}
