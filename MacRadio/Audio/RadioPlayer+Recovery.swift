//
//  RadioPlayer+Recovery.swift
//  MacRadio
//

import Foundation
import AVFoundation
import Combine

extension RadioPlayer {

    // MARK: - AVPlayer Observation

    func observe(
        player: AVPlayer,
        item: AVPlayerItem
    ) {
        playerCancellables.removeAll()

        item.publisher(
            for: \.status,
            options: [.initial, .new]
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self, weak player, weak item] status in
            guard let self,
                  let player,
                  let item,
                  self.player === player,
                  self.playerItem === item else {
                return
            }

            self.handleItemStatus(
                status
            )
        }
        .store(
            in: &playerCancellables
        )

        player.publisher(
            for: \.timeControlStatus,
            options: [.initial, .new]
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self, weak player, weak item] status in
            guard let self,
                  let player,
                  let item,
                  self.player === player,
                  self.playerItem === item else {
                return
            }

            self.handleTimeControlStatus(
                status
            )
        }
        .store(
            in: &playerCancellables
        )
    }

    func handleItemStatus(
        _ status: AVPlayerItem.Status
    ) {
        switch status {
        case .unknown:
            if state != .paused,
               state != .failed,
               state != .reconnecting {
                state = .connecting
            }

        case .readyToPlay:
            if player?.timeControlStatus ==
                .waitingToPlayAtSpecifiedRate
            {
                beginStallDetection()
            }

        case .failed:
            handlePlaybackFailure()

        @unknown default:
            handlePlaybackFailure()
        }
    }

    func handleTimeControlStatus(
        _ status: AVPlayer.TimeControlStatus
    ) {
        switch status {
        case .paused:
            guard state != .failed,
                  state != .reconnecting else {
                return
            }

            cancelStallDetection()

            guard player?.currentItem?.status ==
                    .readyToPlay else {
                return
            }

            if state != .connecting {
                state = .paused
            }

        case .waitingToPlayAtSpecifiedRate:
            guard state != .failed,
                  state != .reconnecting else {
                return
            }

            state = .buffering
            beginStallDetection()

        case .playing:
            guard state != .failed,
                  state != .reconnecting,
                  player?.currentItem?.status
                    == .readyToPlay else {
                return
            }

            cancelStallDetection()
            reconnectAttempts = 0
            state = .playing

        @unknown default:
            break
        }
    }

    // MARK: - Stall Detection

    func beginStallDetection() {
        guard currentStation != nil,
              state == .buffering else {
            return
        }

        cancelStallDetection()

        let timeout = stallTimeoutNanoseconds

        stallTask = Task { [weak self] in
            do {
                try await Task.sleep(
                    nanoseconds: timeout
                )
            } catch {
                return
            }

            guard !Task.isCancelled,
                  let self,
                  self.state == .buffering,
                  self.currentStation != nil else {
                return
            }

            self.stallTask = nil

            self.handlePlaybackFailure()
        }
    }

    func cancelStallDetection() {
        stallTask?.cancel()
        stallTask = nil
    }

    // MARK: - Reconnect

    func handlePlaybackFailure() {
        cancelStallDetection()

        guard currentStation != nil else {
            teardownCurrentStream()
            state = .failed
            return
        }

        guard reconnectAttempts < maxReconnectAttempts else {
            teardownCurrentStream()
            state = .failed

            return
        }

        reconnectAttempts += 1

        let reconnectDelay = reconnectDelayNanoseconds(
            forAttempt: reconnectAttempts
        )

        state = .reconnecting

        reconnectTask?.cancel()

        reconnectTask = Task { [weak self] in
            do {
                try await Task.sleep(
                    nanoseconds:
                        reconnectDelay
                )
            } catch {
                return
            }

            guard !Task.isCancelled,
                  let self,
                  self.state == .reconnecting,
                  let station = self.currentStation else {
                return
            }

            self.reconnectTask = nil

            self.reconnect(
                station: station
            )
        }
    }

    func reconnect(
        station: RadioStation
    ) {
        guard state == .reconnecting else {
            return
        }

        teardownCurrentStream()

        state = .connecting

        startStream(
            for: station
        )
    }

    func cancelReconnect() {
        reconnectTask?.cancel()
        reconnectTask = nil
    }

    // MARK: - Observer Cleanup

    func resetPlayerObservers() {
        playerCancellables.removeAll()
    }
}
