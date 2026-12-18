//
//  RadioPlayer.swift
//  MacRadio
//

import Foundation
import Combine
import AVFoundation

@MainActor
final class RadioPlayer: ObservableObject {

    @Published var state: PlayerState = .stopped
    @Published var currentStation: RadioStation?
    @Published var currentTrack: Track?

    var currentArtist: String {
        currentTrack?.artist ?? ""
    }

    var currentTitle: String {
        currentTrack?.title ?? ""
    }

    var player: AVPlayer?
    var playerItem: AVPlayerItem?

    let settings: AppSettings
    let metadataService: MetadataService

    private var cancellables = Set<AnyCancellable>()
    var playerCancellables = Set<AnyCancellable>()

    var reconnectTask: Task<Void, Never>?
    var stallTask: Task<Void, Never>?

    var reconnectAttempts = 0
    var shouldResumeAfterSystemPause = false
    var shouldRestartOnResume = false

    let maxReconnectAttempts = 3
    let baseReconnectDelayNanoseconds: UInt64 = 2_000_000_000
    let maxReconnectDelayNanoseconds: UInt64 = 16_000_000_000
    let stallTimeoutNanoseconds: UInt64 = 3_000_000_000

    func reconnectDelayNanoseconds(
        forAttempt attempt: Int
    ) -> UInt64 {
        let exponent = UInt64(
            min(
                max(attempt - 1, 0),
                3
            )
        )

        let delay =
            baseReconnectDelayNanoseconds << exponent

        return min(
            delay,
            maxReconnectDelayNanoseconds
        )
    }

    init(
        settings: AppSettings,
        artworkService: ArtworkService
    ) {
        self.settings = settings
        self.metadataService = MetadataService(
            artworkService: artworkService
        )

        metadataService.$currentTrack
            .receive(on: DispatchQueue.main)
            .sink { [weak self] track in
                self?.currentTrack = track
            }
            .store(
                in: &cancellables
            )

        settings.$volume
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.applyVolume()
            }
            .store(
                in: &cancellables
            )

        settings.$isMuted
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.applyVolume()
            }
            .store(
                in: &cancellables
            )
    }

    deinit {
        reconnectTask?.cancel()
        stallTask?.cancel()
        player?.pause()

        let metadataService = metadataService

        Task { @MainActor in
            metadataService.stop()
        }

        playerCancellables.removeAll()
    }
}
