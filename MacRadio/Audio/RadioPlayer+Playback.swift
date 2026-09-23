//
//  RadioPlayer+Playback.swift
//  MacRadio
//

import Foundation
import AVFoundation


extension RadioPlayer {

    // MARK: - Playback

    func play(
        station: RadioStation
    ) {

        reconnectAttempts = 0

        teardownCurrentStream()

        currentStation = station
        state = .connecting

        startStream(
            for: station
        )
    }


    func retry() {

        guard let station = currentStation else {

            state = .stopped

            return
        }

        play(
            station: station
        )
    }


    func toggle() {

        switch state {

        case .playing:
            pause()

        case .paused:
            resume()

        case .failed:
            retry()

        default:

            if let station = currentStation {

                play(
                    station: station
                )
            }
        }
    }


    func pause() {

        guard player != nil else {
            return
        }

        cancelReconnect()
        cancelStallDetection()

        player?.pause()

        state = .paused
    }


    func resume() {

        guard let player else {
            return
        }

        reconnectAttempts = 0

        cancelStallDetection()

        applyVolume()

        player.play()
    }


    func resumeAfterSystemPause() {

        guard let station = currentStation else {

            state = .stopped

            return
        }

        reconnectAttempts = 0

        teardownCurrentStream()

        state = .connecting

        startStream(
            for: station
        )
    }


    func stop() {

        reconnectAttempts = 0

        teardownCurrentStream()

        currentStation = nil
        state = .stopped
    }


    func clearError() {

        cancelReconnect()
        cancelStallDetection()

        reconnectAttempts = 0

        if currentStation != nil {
            state = .connecting
        } else {
            state = .stopped
        }
    }


    // MARK: - Player Setup

    func preparePlayer(
        for station: RadioStation
    ) -> AVPlayer {

        let item = AVPlayerItem(
            url: station.streamURL
        )

        playerItem = item

        let newPlayer = AVPlayer(
            playerItem: item
        )

        player = newPlayer

        observe(
            player: newPlayer,
            item: item
        )

        applyVolume()

        metadataService.start(
            url: station.streamURL
        )

        return newPlayer
    }

    // MARK: - Stream Lifecycle

    func teardownCurrentStream() {

        cancelReconnect()
        cancelStallDetection()

        resetPlayerObservers()

        player?.pause()
        player = nil
        playerItem = nil

        metadataService.stop()

        currentTrack = nil
    }

    func startStream(
        for station: RadioStation
    ) {

        let newPlayer =
            preparePlayer(
                for: station
            )

        newPlayer.play()
    }
}
