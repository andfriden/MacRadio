//
//  PlayerStatusView.swift
//  MacRadio
//

import SwiftUI
import AppKit


struct PlayerStatusView: View {

    @EnvironmentObject var appState: AppState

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
        }
    }


    // MARK: - Compact

    private var compactLayout: some View {

        HStack(
            alignment: .top,
            spacing: 12
        ) {

            artworkView(
                width: 88,
                height: 88
            )

            VStack(
                alignment: .leading,
                spacing: 7
            ) {

                compactTrackInfo

                compactPlaybackControls

                compactVolumeControls
            }
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
        }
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
    }


    // MARK: - Classic Track Info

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
    }


    // MARK: - Compact Track Info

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
    }


    // MARK: - Compact Playback

    private var compactPlaybackControls: some View {

        HStack(spacing: 6) {

            compactPlaybackButton(
                systemName: "backward.fill",
                action: previousStation
            )


            Button {

                appState.player.toggle()

            } label: {

                Image(
                    systemName:
                        playPauseIcon
                )
                .font(
                    .system(
                        size: 11,
                        weight: .bold
                    )
                )
                .frame(
                    width: 44,
                    height: 30
                )
                .background {

                    RoundedRectangle(
                        cornerRadius: 8,
                        style: .continuous
                    )
                    .fill(
                        Color.white.opacity(0.11)
                    )
                }
            }
            .buttonStyle(.plain)
            .disabled(isPlayerBusy)
            .opacity(
                isPlayerBusy
                ? 0.55
                : 1
            )


            compactPlaybackButton(
                systemName: "forward.fill",
                action: nextStation
            )
        }
        .frame(
            maxWidth: .infinity,
            alignment: .center
        )
    }


    private func compactPlaybackButton(
        systemName: String,
        action: @escaping () -> Void
    ) -> some View {

        Button(
            action: action
        ) {

            Image(
                systemName: systemName
            )
            .font(
                .system(
                    size: 10,
                    weight: .bold
                )
            )
            .frame(
                width: 30,
                height: 30
            )
            .background {

                RoundedRectangle(
                    cornerRadius: 8,
                    style: .continuous
                )
                .fill(
                    Color.white.opacity(0.08)
                )
            }
        }
        .buttonStyle(.plain)
    }


    // MARK: - Compact Volume

    private var compactVolumeControls: some View {

        HStack(spacing: 7) {

            Button {

                appState.player.toggleMute()

            } label: {

                Image(
                    systemName:
                        appState.settings.isMuted
                        ? "speaker.slash.fill"
                        : "speaker.wave.1.fill"
                )
                .font(
                    .system(
                        size: 10,
                        weight: .semibold
                    )
                )
                .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)


            Slider(
                value:
                    $appState.settings.volume,
                in: 0...1
            )
            .tint(.secondary)


            Text(
                "\(Int(appState.settings.volume * 100))%"
            )
            .font(
                .caption2.monospacedDigit()
            )
            .foregroundStyle(.secondary)
            .frame(
                width: 29,
                alignment: .trailing
            )
        }
    }


    // MARK: - Player State

    private var isPlayerBusy: Bool {

        switch player.state {

        case .connecting,
             .buffering,
             .reconnecting:

            return true

        case .stopped,
             .playing,
             .paused,
             .failed:

            return false
        }
    }


    private var playPauseIcon: String {

        switch player.state {

        case .playing:
            return "pause.fill"

        case .connecting,
             .buffering:
            return "hourglass"

        case .reconnecting:
            return "arrow.clockwise"

        case .failed:
            return "exclamationmark.triangle"

        case .paused,
             .stopped:
            return "play.fill"
        }
    }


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


    // MARK: - Station Navigation

    private func nextStation() {

        if let station =
            appState.stationManager.nextStation()
        {

            appState.player.play(
                station: station
            )
        }
    }


    private func previousStation() {

        if let station =
            appState.stationManager.previousStation()
        {

            appState.player.play(
                station: station
            )
        }
    }
}
