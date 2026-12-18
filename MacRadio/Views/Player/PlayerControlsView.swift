//
//  PlayerControlsView.swift
//  MacRadio
//

import SwiftUI

struct PlayerControlsView: View {

    enum Layout {
        case classic
        case compact
    }

    @ObservedObject private var player: RadioPlayer
    @ObservedObject private var settings: AppSettings

    private let layout: Layout
    private let statusColor: Color

    private let previousStation: () -> Void
    private let nextStation: () -> Void

    init(
        player: RadioPlayer,
        settings: AppSettings,
        layout: Layout,
        statusColor: Color,
        previousStation: @escaping () -> Void,
        nextStation: @escaping () -> Void
    ) {
        self.player = player
        self.settings = settings
        self.layout = layout
        self.statusColor = statusColor
        self.previousStation = previousStation
        self.nextStation = nextStation
    }

    var body: some View {
        switch layout {
        case .classic:
            classicControls

        case .compact:
            compactControls
        }
    }

    // MARK: - Classic

    private var classicControls: some View {
        VStack(spacing: 14) {
            playbackControls(
                buttonHeight: 40,
                iconSize: 13,
                playIconSize: 15,
                spacing: 10
            )

            volumeControls(
                iconSize: 12,
                percentageWidth: 38
            )
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Compact

    private var compactControls: some View {
        VStack(spacing: 7) {
            playbackControls(
                buttonHeight: 30,
                iconSize: 10,
                playIconSize: 11,
                spacing: 6
            )

            volumeControls(
                iconSize: 10,
                percentageWidth: 30
            )
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Playback

    private func playbackControls(
        buttonHeight: CGFloat,
        iconSize: CGFloat,
        playIconSize: CGFloat,
        spacing: CGFloat
    ) -> some View {
        HStack(spacing: spacing) {
            navigationButton(
                systemName: "backward.fill",
                accessibilityLabel: "Previous station",
                height: buttonHeight,
                iconSize: iconSize,
                action: previousStation
            )

            Button {
                player.toggle()
            } label: {
                Image(
                    systemName: playPauseIcon
                )
                .font(
                    .system(
                        size: playIconSize,
                        weight: .bold
                    )
                )
                .frame(
                    maxWidth: .infinity
                )
                .frame(
                    height: buttonHeight
                )
                .background {
                    RoundedRectangle(
                        cornerRadius:
                            layout == .classic ? 10 : 8,
                        style: .continuous
                    )
                    .fill(
                        playButtonBackground
                    )
                }
                .contentShape(
                    RoundedRectangle(
                        cornerRadius:
                            layout == .classic ? 10 : 8,
                        style: .continuous
                    )
                )
                .accessibilityHidden(true)
            }
            .buttonStyle(.plain)
            .disabled(isPlayerBusy)
            .opacity(
                isPlayerBusy ? 0.55 : 1
            )
            .accessibilityLabel(playPauseAccessibilityLabel)
            .help(playPauseAccessibilityLabel)

            navigationButton(
                systemName: "forward.fill",
                accessibilityLabel: "Next station",
                height: buttonHeight,
                iconSize: iconSize,
                action: nextStation
            )
        }
    }

    private func navigationButton(
        systemName: String,
        accessibilityLabel: String,
        height: CGFloat,
        iconSize: CGFloat,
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
                    size: iconSize,
                    weight: .bold
                )
            )
            .frame(
                maxWidth: .infinity
            )
            .frame(
                height: height
            )
            .background {
                RoundedRectangle(
                    cornerRadius:
                        layout == .classic ? 10 : 8,
                    style: .continuous
                )
                .fill(
                    Color.white.opacity(0.08)
                )
            }
            .contentShape(
                RoundedRectangle(
                    cornerRadius:
                        layout == .classic ? 10 : 8,
                    style: .continuous
                )
            )
            .accessibilityHidden(true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .help(accessibilityLabel)
    }

    private var playButtonBackground: Color {
        switch player.state {
        case .playing:
            return statusColor.opacity(0.28)

        case .connecting,
             .buffering,
             .reconnecting,
             .failed:
            return statusColor.opacity(0.20)

        case .paused,
             .stopped:
            return Color.white.opacity(0.11)
        }
    }

    // MARK: - Volume

    private func volumeControls(
        iconSize: CGFloat,
        percentageWidth: CGFloat
    ) -> some View {
        HStack(spacing: 8) {
            Button {
                player.toggleMute()
            } label: {
                Image(
                    systemName:
                        settings.isMuted
                        ? "speaker.slash.fill"
                        : "speaker.wave.1.fill"
                )
                .font(
                    .system(
                        size: iconSize,
                        weight: .semibold
                    )
                )
                .foregroundStyle(.secondary)
                .frame(
                    width: 22,
                    height: 22
                )
                .contentShape(Rectangle())
                .accessibilityHidden(true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                settings.isMuted
                    ? "Unmute"
                    : "Mute"
            )
            .help(
                settings.isMuted
                    ? "Unmute"
                    : "Mute"
            )

            Slider(
                value: $settings.volume,
                in: 0...1
            )
            .tint(
                layout == .classic
                    ? statusColor
                    : .secondary
            )
            .frame(
                maxWidth: .infinity
            )
            .accessibilityLabel("Volume")
            .accessibilityValue(
                "\(Int(settings.volume * 100))%"
            )

            Text(
                "\(Int(settings.volume * 100))%"
            )
            .font(
                layout == .classic
                    ? .caption.monospacedDigit()
                    : .caption2.monospacedDigit()
            )
            .foregroundStyle(.secondary)
            .frame(
                width: percentageWidth,
                alignment: .trailing
            )
            .accessibilityHidden(true)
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

    private var playPauseAccessibilityLabel: String {
        switch player.state {
        case .playing:
            return "Pause"

        case .connecting,
             .buffering:
            return "Connecting"

        case .reconnecting:
            return "Reconnecting"

        case .failed:
            return "Retry"

        case .paused,
             .stopped:
            return "Play"
        }
    }
}
