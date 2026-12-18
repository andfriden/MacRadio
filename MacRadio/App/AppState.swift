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
            from: notificationService
        )

        restoreCurrentStation()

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

        func play(_ station: RadioStation?) {
            guard let station else {
                return
            }

            player.play(station: station)
        }

        let mediaCommandService = MediaCommandService(
            player: player,
            artworkService: artworkService,
            nextStation: {
                play(stationManager.nextStation())
            },
            previousStation: {
                play(stationManager.previousStation())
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

    func play(
        _ station: RadioStation
    ) {
        stationManager.select(station)
        player.play(station: station)
    }

    func deleteStation(
        _ station: RadioStation
    ) {
        let wasCurrentStation =
            player.currentStation?.id == station.id

        guard stationManager.deleteStation(
            station
        ) == nil else {
            return
        }

        if wasCurrentStation {
            player.stop()
        }
    }

    func playNextStation() {
        guard let station = stationManager.nextStation() else {
            return
        }

        player.play(station: station)
    }

    func playPreviousStation() {
        guard let station = stationManager.previousStation() else {
            return
        }

        player.play(station: station)
    }

    private func restoreCurrentStation() {
        guard let station =
            stationManager.currentStation else {
            return
        }

        player.currentStation = station

        if settings.restoreLastStationOnLaunch {
            player.play(station: station)
        }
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
