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
        cancelReconnect()
        cancelStallDetection()
        reconnectAttempts = 0

        resetPlayback()

        currentStation = station
        currentTrack = nil
        state = .connecting

        let newPlayer = preparePlayer(
            for: station
        )

        newPlayer.play()

        print(
            "PLAY:",
            station.name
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
            guard let station = currentStation else {
                return
            }

            play(
                station: station
            )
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

        cancelReconnect()
        cancelStallDetection()
        reconnectAttempts = 0

        resetPlayback()

        currentTrack = nil
        state = .connecting

        let newPlayer = preparePlayer(
            for: station
        )

        newPlayer.play()

        print(
            "PLAYER SYSTEM RESUME:",
            station.name
        )
    }

    func stop() {
        cancelReconnect()
        cancelStallDetection()
        reconnectAttempts = 0

        resetPlayback()

        currentStation = nil
        currentTrack = nil
        state = .stopped
    }

    func clearError() {
        cancelReconnect()
        cancelStallDetection()
        reconnectAttempts = 0

        state = currentStation == nil
            ? .stopped
            : .connecting
    }

    // MARK: - Player Setup

     func preparePlayer(
        for station: RadioStation
    ) -> AVPlayer {
        let item = AVPlayerItem(
            url: station.streamURL
        )

        let newPlayer = AVPlayer(
            playerItem: item
        )

        playerItem = item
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

    // MARK: - Player Reset

     func resetPlayback() {
        resetPlayerObservers()

        player?.pause()

        player = nil
        playerItem = nil

        metadataService.stop()
    }
}
