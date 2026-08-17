//
//  MenuBarView.swift
//  MacRadio
//

import SwiftUI
import AppKit


struct MenuBarView: View {

    @EnvironmentObject var appState: AppState


    var body: some View {

        VStack(spacing: 0) {

            header

            PlayerStatusView(
                player: appState.player,
                artworkService: appState.artworkService
            )
            .padding(.top, 12)


            if appState.settings.playerLayout == .classic {

                playbackControls
                    .padding(.top, 14)

                volumeControls
                    .padding(.top, 14)
            }


            Divider()
                .opacity(0.35)
                .padding(.vertical, 14)


            MenuBarFavoritesView()


            MenuBarStationListView()
                .padding(.top, 12)


            Divider()
                .opacity(0.35)
                .padding(.vertical, 14)


            quitButton
                .padding(.bottom, 2)
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .frame(
            width: 320
        )
        .background(
            .ultraThinMaterial
        )
    }


    // MARK: - Header

    private var header: some View {

        HStack(spacing: 9) {

            Image(
                systemName:
                    "dot.radiowaves.left.and.right"
            )
            .font(
                .system(
                    size: 15,
                    weight: .semibold
                )
            )
            .foregroundStyle(
                playerStatusColor
            )


            Text("MacRadio")
                .font(
                    .system(
                        .headline,
                        design: .rounded
                    )
                    .weight(.semibold)
                )


            Spacer()


            statusBadge
        }
    }


    private var statusBadge: some View {

        HStack(spacing: 5) {

            Circle()
                .fill(
                    playerStatusColor
                )
                .frame(
                    width: 6,
                    height: 6
                )


            Text(
                playerStatusTitle
            )
            .font(
                .system(
                    size: 10,
                    weight: .bold,
                    design: .rounded
                )
            )
            .tracking(0.5)
        }
        .foregroundStyle(
            playerStatusColor
        )
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background {

            Capsule()
                .fill(
                    playerStatusColor
                        .opacity(0.12)
                )
        }
    }


    // MARK: - Playback Controls

    private var playbackControls: some View {

        HStack(spacing: 14) {

            playbackButton(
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
                        size: 15,
                        weight: .bold
                    )
                )
                .frame(
                    width: 52,
                    height: 38
                )
                .background {

                    RoundedRectangle(
                        cornerRadius: 10,
                        style: .continuous
                    )
                    .fill(
                        Color.white.opacity(0.11)
                    )
                }
            }
            .buttonStyle(.plain)
            .disabled(
                isPlayerBusy
            )
            .opacity(
                isPlayerBusy
                ? 0.55
                : 1
            )


            playbackButton(
                systemName: "forward.fill",
                action: nextStation
            )
        }
    }


    private func playbackButton(
        systemName: String,
        action: @escaping () -> Void
    ) -> some View {

        Button(
            action: action
        ) {

            Image(
                systemName:
                    systemName
            )
            .font(
                .system(
                    size: 13,
                    weight: .bold
                )
            )
            .frame(
                width: 52,
                height: 38
            )
            .background {

                RoundedRectangle(
                    cornerRadius: 10,
                    style: .continuous
                )
                .fill(
                    Color.white.opacity(0.08)
                )
            }
        }
        .buttonStyle(.plain)
    }


    private var isPlayerBusy: Bool {

        switch appState.player.state {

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


    // MARK: - Volume Controls

    private var volumeControls: some View {

        HStack(spacing: 9) {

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
                        size: 12,
                        weight: .semibold
                    )
                )
                .foregroundStyle(
                    .secondary
                )
            }
            .buttonStyle(.plain)


            Slider(
                value:
                    $appState.settings.volume,
                in: 0...1
            )
            .tint(
                playerStatusColor
            )
            .frame(
                width: 154
            )


            Text(
                "\(Int(appState.settings.volume * 100))%"
            )
            .font(
                .caption.monospacedDigit()
            )
            .foregroundStyle(
                .secondary
            )
            .frame(
                width: 34,
                alignment: .trailing
            )
        }
    }


    // MARK: - Quit

    private var quitButton: some View {

        Button {

            NSApplication.shared
                .terminate(nil)

        } label: {

            Label(
                "Quit MacRadio",
                systemImage:
                    "xmark.circle"
            )
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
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
        .foregroundStyle(
            .secondary
        )
    }


    // MARK: - Play / Pause Icon

    private var playPauseIcon: String {

        switch appState.player.state {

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


    // MARK: - Status

    private var playerStatusTitle: String {

        switch appState.player.state {

        case .playing:
            return "ON AIR"

        case .connecting:
            return "CONNECTING"

        case .buffering:
            return "BUFFERING"

        case .reconnecting:
            return "RECONNECTING"

        case .failed:
            return "OFFLINE"

        case .paused:
            return "PAUSED"

        case .stopped:
            return "READY"
        }
    }


    private var playerStatusColor: Color {

        switch appState.player.state {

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


    // MARK: - Stations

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
