//
//  PlayerStatusView.swift
//  MacRadio
//

import SwiftUI
import AppKit

struct PlayerStatusView: View {

    @EnvironmentObject private var appState: AppState

    @ObservedObject var player: RadioPlayer
    @ObservedObject var artworkService: ArtworkService

    var body: some View {
        switch appState.settings.playerLayout {
        case .classic:
            classicLayout

        case .compact:
            compactLayout
        }
    }

    // MARK: - Classic

    private var classicLayout: some View {
        VStack(spacing: 12) {
            artworkView(
                width: 176,
                height: 176
            )

            classicTrackInfo

            PlayerControlsView(
                player: player,
                settings: appState.settings,
                layout: .classic,
                statusColor: playerStatusColor,
                previousStation: previousStation,
                nextStation: nextStation
            )
        }
    }

    // MARK: - Compact

    private var compactLayout: some View {
        VStack(spacing: 10) {
            HStack(
                alignment: .center,
                spacing: 12
            ) {
                artworkView(
                    width: 88,
                    height: 88
                )

                compactTrackInfo
            }

            PlayerControlsView(
                player: player,
                settings: appState.settings,
                layout: .compact,
                statusColor: playerStatusColor,
                previousStation: previousStation,
                nextStation: nextStation
            )
        }
        .frame(
            maxWidth: .infinity
        )
    }

    // MARK: - Artwork

    private func artworkView(
        width: CGFloat,
        height: CGFloat
    ) -> some View {
        Group {
            if let image = artworkService.image {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "music.note")
                    .font(
                        .system(
                            size:
                                width >= 120
                                ? 42
                                : 24
                        )
                    )
                    .foregroundStyle(.secondary)
                    .frame(
                        maxWidth: .infinity,
                        maxHeight: .infinity
                    )
            }
        }
        .frame(
            width: width,
            height: height
        )
        .background(
            Color.white.opacity(0.06)
        )
        .clipShape(
            RoundedRectangle(
                cornerRadius:
                    width >= 120
                    ? 14
                    : 10,
                style: .continuous
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius:
                    width >= 120
                    ? 14
                    : 10,
                style: .continuous
            )
            .stroke(
                Color.white.opacity(0.08),
                lineWidth: 1
            )
        }
        .artworkPulse(
            isActive:
                player.state == .playing
        )
        .accessibilityHidden(true)
    }

    // MARK: - Track Info

    private var classicTrackInfo: some View {
        VStack(spacing: 4) {
            Text(
                player.currentTitle.isEmpty
                ? stateTitle
                : player.currentTitle
            )
            .font(
                .system(
                    .headline,
                    design: .rounded
                )
                .weight(.semibold)
            )
            .lineLimit(1)
            .truncationMode(.tail)

            Text(
                player.currentArtist.isEmpty
                ? " "
                : player.currentArtist
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.tail)

            Text(
                player.currentStation?.name
                ?? " "
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.tail)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background {
                Capsule()
                    .fill(
                        Color.white.opacity(0.06)
                    )
            }
        }
        .frame(
            maxWidth: .infinity,
            minHeight: 48,
            alignment: .top
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(trackAccessibilityLabel)
    }

    private var trackAccessibilityLabel: String {
        var parts: [String] = [
            player.currentTitle.isEmpty
                ? stateTitle
                : player.currentTitle
        ]

        if !player.currentArtist.isEmpty {
            parts.append(player.currentArtist)
        }

        if let stationName = player.currentStation?.name {
            parts.append(stationName)
        }

        return parts.joined(separator: ", ")
    }

    private var compactTrackInfo: some View {
        VStack(
            alignment: .leading,
            spacing: 4
        ) {
            Text(
                player.currentTitle.isEmpty
                ? stateTitle
                : player.currentTitle
            )
            .font(
                .system(
                    .subheadline,
                    design: .rounded
                )
                .weight(.semibold)
            )
            .lineLimit(1)
            .truncationMode(.tail)

            Text(
                player.currentArtist.isEmpty
                ? " "
                : player.currentArtist
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.tail)

            Text(
                player.currentStation?.name
                ?? " "
            )
            .font(.caption2)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.tail)
        }
        .frame(
            maxWidth: .infinity,
            minHeight: 48,
            alignment: .topLeading
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(trackAccessibilityLabel)
    }

    // MARK: - State

    private var stateTitle: String {
        switch player.state {
        case .connecting:
            return "Connecting…"

        case .buffering:
            return "Buffering…"

        case .reconnecting:
            return "Reconnecting…"

        case .failed:
            return "Playback error"

        case .stopped:
            return "No station selected"

        case .playing,
             .paused:
            return "Unknown Track"
        }
    }

    private var playerStatusColor: Color {
        switch player.state {
        case .playing:
            return .green

        case .connecting:
            return .blue

        case .buffering:
            return .yellow

        case .reconnecting:
            return .orange

        case .failed:
            return .red

        case .paused,
             .stopped:
            return .secondary
        }
    }

    // MARK: - Station Navigation

    private func nextStation() {
        guard let station =
            appState.stationManager.nextStation()
        else {
            return
        }

        appState.player.play(
            station: station
        )
    }

    private func previousStation() {
        guard let station =
            appState.stationManager.previousStation()
        else {
            return
        }

        appState.player.play(
            station: station
        )
    }
}
