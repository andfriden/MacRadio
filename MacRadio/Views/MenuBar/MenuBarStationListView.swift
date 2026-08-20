//
//  MenuBarStationListView.swift
//  MacRadio
//

import SwiftUI

struct MenuBarStationListView: View {

    @EnvironmentObject private var appState: AppState
    @Environment(\.openSettings) private var openSettings

    @State private var showingAllStations = false

    var body: some View {
        if showingAllStations {
            AllStationsView(
                isPresented: $showingAllStations
            )
        } else {
            recentStationsView
        }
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
            showingAllStations = true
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
    }

    private var settingsButton: some View {
        Button {
            openSettings()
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
        }
        .buttonStyle(.plain)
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
    }
}
