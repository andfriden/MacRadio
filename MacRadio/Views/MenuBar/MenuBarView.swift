//
//  MenuBarView.swift
//  MacRadio
//

import SwiftUI
import AppKit

struct MenuBarView: View {

    private enum OverlayPage: Equatable {
        case allStations
        case settings
    }

    @EnvironmentObject private var appState: AppState
    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    @State private var overlay: OverlayPage?

    var body: some View {
        mainContent
            .opacity(overlay == nil ? 1 : 0)
            .allowsHitTesting(overlay == nil)
            .accessibilityHidden(overlay != nil)
            .overlay(alignment: .topTrailing) {
                overlayContent
            }
            .clipped()
            .frame(
                width: 320
            )
            .background(
                .ultraThinMaterial
            )
            .animation(
                reduceMotion
                    ? nil
                    : .easeInOut(duration: 0.22),
                value: overlay
            )
    }

    // MARK: - Main Content

    private var mainContent: some View {
        VStack(spacing: 0) {
            header

            PlayerStatusView(
                player: appState.player,
                artworkService: appState.artworkService
            )
            .padding(.top, 12)

            Divider()
                .opacity(0.35)
                .padding(.vertical, 14)

            MenuBarFavoritesView()

            MenuBarStationListView(
                onShowAllStations: {
                    overlay = .allStations
                },
                onOpenSettings: {
                    overlay = .settings
                }
            )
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
    }

    // MARK: - Overlay

    @ViewBuilder
    private var overlayContent: some View {
        switch overlay {
        case .allStations:
            AllStationsView(
                isPresented: Binding(
                    get: {
                        overlay == .allStations
                    },
                    set: { isPresented in
                        if !isPresented {
                            overlay = nil
                        }
                    }
                )
            )
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity,
                alignment: .top
            )
            .transition(
                reduceMotion
                    ? .identity
                    : .move(edge: .trailing)
            )

        case .settings:
            SettingsView {
                overlay = nil
            }
            .environmentObject(appState)
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity,
                alignment: .top
            )
            .transition(
                reduceMotion
                    ? .identity
                    : .move(edge: .trailing)
            )

        case nil:
            EmptyView()
        }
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
            .accessibilityHidden(true)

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
                .accessibilityHidden(true)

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
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Player status")
        .accessibilityValue(playerStatusTitle)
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
        .foregroundStyle(.secondary)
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
}
