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
        shouldResumeAfterSystemPause = false
        shouldRestartOnResume = false

        teardownCurrentStream()

        currentStation = station
        state = .connecting

        startStream(
            for: station
        )
    }

    func retry() {
        guard let station = currentStation else {
            cancelReconnect()
            cancelStallDetection()
            reconnectAttempts = 0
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
        guard currentStation != nil else {
            return
        }

        let wasConnecting =
            state == .connecting
                || state == .buffering
                || state == .reconnecting

        let hasUsablePlayer =
            player != nil
                && player?.currentItem?.status != .failed

        shouldRestartOnResume =
            wasConnecting || !hasUsablePlayer

        cancelReconnect()
        cancelStallDetection()

        player?.pause()
        state = .paused
    }

    func resume() {
        guard let station = currentStation else {
            state = .stopped
            return
        }

        reconnectAttempts = 0
        shouldResumeAfterSystemPause = false
        cancelReconnect()
        cancelStallDetection()

        let needsRestart =
            shouldRestartOnResume
                || player == nil
                || player?.currentItem?.status == .failed

        shouldRestartOnResume = false

        guard !needsRestart,
              let player else {
            restartStream(
                for: station
            )

            return
        }

        applyVolume()
        state = .playing

        player.play()
    }

    func pauseForSystem() {
        guard !shouldResumeAfterSystemPause,
              currentStation != nil else {
            return
        }

        switch state {
        case .playing,
             .connecting,
             .buffering,
             .reconnecting:
            pause()

            if state == .paused {
                shouldResumeAfterSystemPause = true
            }

        case .paused,
             .stopped,
             .failed:
            break
        }
    }

    func resumeAfterSystemPauseIfNeeded() {
        guard shouldResumeAfterSystemPause else {
            return
        }

        shouldResumeAfterSystemPause = false

        guard state == .paused else {
            return
        }

        resumeAfterSystemPause()
    }

    func resumeAfterSystemPause() {
        shouldResumeAfterSystemPause = false
        shouldRestartOnResume = false

        guard let station = currentStation else {
            state = .stopped
            return
        }

        reconnectAttempts = 0

        restartStream(
            for: station
        )
    }

    func stop() {
        reconnectAttempts = 0
        shouldResumeAfterSystemPause = false
        shouldRestartOnResume = false

        teardownCurrentStream()

        currentStation = nil
        state = .stopped
    }

    func clearError() {
        retry()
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

    // MARK: - Stream Helpers

    func resetPlayback() {
        resetPlayerObservers()

        player?.pause()

        player = nil
        playerItem = nil

        metadataService.stop()
    }

    func teardownCurrentStream() {
        cancelReconnect()
        cancelStallDetection()

        resetPlayback()

        currentTrack = nil
    }

    func startStream(
        for station: RadioStation
    ) {
        let newPlayer = preparePlayer(
            for: station
        )

        newPlayer.play()
    }

    func restartStream(
        for station: RadioStation
    ) {
        teardownCurrentStream()
        state = .connecting
        startStream(
            for: station
        )
    }
}
