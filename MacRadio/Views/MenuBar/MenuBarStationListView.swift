//
//  MenuBarStationListView.swift
//  MacRadio
//

import SwiftUI

struct MenuBarStationListView: View {

    @EnvironmentObject private var appState: AppState

    let onShowAllStations: () -> Void
    let onOpenSettings: () -> Void

    var body: some View {
        recentStationsView
    }

    // MARK: - Recent Stations

    private var recentStationsView: some View {
        VStack(
            alignment: .leading,
            spacing: 8
        ) {
            sectionHeader("Recent Stations")

            if appState.stationManager.recentStations.isEmpty {
                emptyState
            } else {
                recentStationsList
            }

            navigationButtons
        }
    }

    private var recentStationsList: some View {
        VStack(spacing: 0) {
            ForEach(
                appState.stationManager.recentStations
            ) { station in
                recentStationRow(station)
            }
        }
        .background(
            RoundedRectangle(
                cornerRadius: 11,
                style: .continuous
            )
            .fill(
                Color.white.opacity(0.055)
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: 11,
                style: .continuous
            )
            .stroke(
                Color.white.opacity(0.045),
                lineWidth: 1
            )
        }
    }

    private var emptyState: some View {
        Text("No recent stations")
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.vertical, 4)
    }

    // MARK: - Navigation

    private var navigationButtons: some View {
        HStack(spacing: 8) {
            allStationsButton

            settingsButton
        }
    }

    private var allStationsButton: some View {
        Button {
            onShowAllStations()
        } label: {
            HStack(spacing: 8) {
                Image(
                    systemName:
                        "dot.radiowaves.left.and.right"
                )
                .font(
                    .system(
                        size: 12,
                        weight: .semibold
                    )
                )
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

                Text("All Stations")
                    .font(
                        .system(
                            .subheadline,
                            design: .rounded
                        )
                    )

                Spacer()

                Image(
                    systemName: "chevron.right"
                )
                .font(
                    .system(
                        size: 9,
                        weight: .bold
                    )
                )
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(
                    cornerRadius: 11,
                    style: .continuous
                )
                .fill(
                    Color.white.opacity(0.045)
                )
            )
        }
        .buttonStyle(.plain)
        .accessibilityHint("Show all stations")
        .help("Show all stations")
    }

    private var settingsButton: some View {
        Button {
            onOpenSettings()
        } label: {
            HStack(spacing: 8) {
                Image(
                    systemName: "gearshape"
                )
                .font(
                    .system(
                        size: 12,
                        weight: .semibold
                    )
                )
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

                Text("Settings")
                    .font(
                        .system(
                            .subheadline,
                            design: .rounded
                        )
                    )

                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(
                    cornerRadius: 11,
                    style: .continuous
                )
                .fill(
                    Color.white.opacity(0.045)
                )
            )
        }
        .buttonStyle(.plain)
        .accessibilityHint("Open settings")
        .help("Open settings")
    }

    // MARK: - Station Row

    private func recentStationRow(
        _ station: RadioStation
    ) -> some View {
        HStack(spacing: 9) {
            stationButton(station)

            Spacer()

            favoriteButton(station)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
    }

    private func stationButton(
        _ station: RadioStation
    ) -> some View {
        let current = isCurrent(station)

        return Button {
            select(station)
        } label: {
            HStack(spacing: 9) {
                Image(
                    systemName:
                        current
                        ? "checkmark.circle.fill"
                        : "clock"
                )
                .font(
                    .system(
                        size: 12,
                        weight: .semibold
                    )
                )
                .foregroundStyle(
                    current
                    ? .green
                    : .secondary
                )
                .frame(width: 18)
                .accessibilityHidden(true)

                Text(station.name)
                    .font(
                        .system(
                            .subheadline,
                            design: .rounded
                        )
                    )
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(station.name)
        .accessibilityValue(
            current
                ? "Current station"
                : ""
        )
        .accessibilityHint("Play station")
        .help("Play \(station.name)")
    }

    private func favoriteButton(
        _ station: RadioStation
    ) -> some View {
        let isFavorite = station.isFavorite

        return Button {
            appState.stationManager.toggleFavorite(
                station
            )
        } label: {
            Image(
                systemName:
                    isFavorite
                    ? "star.fill"
                    : "star"
            )
            .font(
                .system(
                    size: 12,
                    weight: .semibold
                )
            )
            .foregroundStyle(
                isFavorite
                ? .yellow
                : .secondary
            )
            .accessibilityHidden(true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            isFavorite
                ? "Remove \(station.name) from favorites"
                : "Add \(station.name) to favorites"
        )
        .help(
            isFavorite
            ? "Remove from favorites"
            : "Add to favorites"
        )
    }

    // MARK: - Actions

    private func select(
        _ station: RadioStation
    ) {
        appState.stationManager.select(station)
        appState.player.play(
            station: station
        )
    }

    private func isCurrent(
        _ station: RadioStation
    ) -> Bool {
        appState.player.currentStation?.id == station.id
    }

    // MARK: - Section Header

    private func sectionHeader(
        _ title: String
    ) -> some View {
        Text(title.uppercased())
            .font(
                .system(
                    size: 11,
                    weight: .bold,
                    design: .rounded
                )
            )
            .tracking(0.8)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 3)
            .accessibilityAddTraits(.isHeader)
    }
}
