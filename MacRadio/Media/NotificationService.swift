//
//  NotificationService.swift
//  MacRadio
//

import Foundation
import AppKit
import Combine
import UserNotifications

@MainActor
final class NotificationService: NSObject, ObservableObject {

    @Published private(set) var authorizationStatus:
        UNAuthorizationStatus = .notDetermined

    private let player: RadioPlayer
    private let settings: AppSettings

    private let center =
        UNUserNotificationCenter.current()

    private var cancellables =
        Set<AnyCancellable>()

    private var lastTrackID: String?
    private var isRequestingAuthorization = false

    init(
        player: RadioPlayer,
        settings: AppSettings
    ) {
        self.player = player
        self.settings = settings

        super.init()
    }

    // MARK: - Start

    func start() {
        cancellables.removeAll()
        lastTrackID = nil
        center.delegate = self

        observeTrack()
        observePlayerState()
        observeStation()
        observeSettings()
        observeApplicationActivation()
        updateAuthorization()
    }

    // MARK: - Authorization

    private func updateAuthorization() {
        guard settings.notificationsEnabled else {
            refreshAuthorizationStatus()
            return
        }

        fetchAuthorizationStatus { [weak self] status in
            guard let self else {
                return
            }

            self.authorizationStatus = status

            if status == .notDetermined {
                self.requestAuthorization()
            }
        }
    }

    private func refreshAuthorizationStatus() {
        fetchAuthorizationStatus { [weak self] status in
            self?.authorizationStatus = status
        }
    }

    private func fetchAuthorizationStatus(
        _ completion: @escaping (UNAuthorizationStatus) -> Void
    ) {
        center.getNotificationSettings {
            notificationSettings in
            let status =
                notificationSettings.authorizationStatus

            Task { @MainActor in
                completion(status)
            }
        }
    }

    private func requestAuthorization() {
        guard !isRequestingAuthorization else {
            return
        }

        isRequestingAuthorization = true

        center.requestAuthorization(
            options: [
                .alert,
                .sound
            ]
        ) { [weak self] _, _ in
            Task { @MainActor [weak self] in
                guard let self else {
                    return
                }

                self.isRequestingAuthorization = false
                self.refreshAuthorizationStatus()
            }
        }
    }

    // MARK: - Observation

    private func observeTrack() {
        player.$currentTrack
            .receive(
                on: DispatchQueue.main
            )
            .sink { [weak self] track in
                self?.handleTrackChange(
                    track
                )
            }
            .store(
                in: &cancellables
            )
    }

    private func observePlayerState() {
        player.$state
            .receive(
                on: DispatchQueue.main
            )
            .sink { [weak self] state in
                guard let self,
                      state == .playing else {
                    return
                }

                self.handleTrackChange(
                    self.player.currentTrack
                )
            }
            .store(
                in: &cancellables
            )
    }

    private func observeStation() {
        player.$currentStation
            .receive(
                on: DispatchQueue.main
            )
            .sink { [weak self] _ in
                self?.lastTrackID = nil
            }
            .store(
                in: &cancellables
            )
    }

    private func observeSettings() {
        settings.$notificationsEnabled
            .receive(
                on: DispatchQueue.main
            )
            .sink { [weak self] enabled in
                guard let self else {
                    return
                }

                if enabled {
                    self.updateAuthorization()
                } else {
                    self.lastTrackID = nil
                    self.refreshAuthorizationStatus()
                }
            }
            .store(
                in: &cancellables
            )
    }

    private func observeApplicationActivation() {
        NotificationCenter.default
            .publisher(
                for: NSApplication.didBecomeActiveNotification
            )
            .receive(
                on: DispatchQueue.main
            )
            .sink { [weak self] _ in
                self?.refreshAuthorizationStatus()
            }
            .store(
                in: &cancellables
            )
    }

    // MARK: - Track Change

    private func handleTrackChange(
        _ track: Track?
    ) {
        guard settings.notificationsEnabled else {
            return
        }

        guard let track else {
            lastTrackID = nil
            return
        }

        guard player.state == .playing else {
            return
        }

        let stationID =
            player.currentStation?.id.uuidString ?? ""

        let trackID =
            "\(stationID)|\(track.artist)|\(track.title)"

        guard trackID != lastTrackID else {
            return
        }

        lastTrackID = trackID

        sendTrackNotification(
            track
        )
    }

    // MARK: - Notification

    private func sendTrackNotification(
        _ track: Track
    ) {
        guard settings.notificationsEnabled,
              authorizationStatus == .authorized
                || authorizationStatus == .provisional else {
            return
        }

        let content =
            UNMutableNotificationContent()

        if track.artist.isEmpty {
            content.title = stationName
            content.body = track.title
        } else {
            content.title = track.artist
            content.body =
                "\(track.title) • \(stationName)"
        }

        content.sound = .default

        let request =
            UNNotificationRequest(
                identifier: UUID().uuidString,
                content: content,
                trigger: nil
            )

        Task {
            try? await center.add(
                request
            )
        }
    }

    // MARK: - Station

    private var stationName: String {
        player.currentStation?.name
            ?? "MacRadio"
    }
}

// MARK: - UNUserNotificationCenterDelegate

extension NotificationService: UNUserNotificationCenterDelegate {

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (
            UNNotificationPresentationOptions
        ) -> Void
    ) {
        completionHandler([
            .banner,
            .sound
        ])
    }
}
