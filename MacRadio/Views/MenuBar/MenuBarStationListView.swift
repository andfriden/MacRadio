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
            SectionHeader("Recent Stations")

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
        .cardBackground()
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
        navigationButton(
            title: "All Stations",
            systemImage: "dot.radiowaves.left.and.right",
            showsChevron: true,
            hint: "Show all stations",
            action: onShowAllStations
        )
    }

    private var settingsButton: some View {
        navigationButton(
            title: "Settings",
            systemImage: "gearshape",
            showsChevron: false,
            hint: "Open settings",
            action: onOpenSettings
        )
    }

    private func navigationButton(
        title: String,
        systemImage: String,
        showsChevron: Bool,
        hint: String,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            action()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(
                        .system(
                            size: 12,
                            weight: .semibold
                        )
                    )
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)

                Text(title)
                    .font(
                        .system(
                            .subheadline,
                            design: .rounded
                        )
                    )

                Spacer()

                if showsChevron {
                    Image(systemName: "chevron.right")
                        .font(
                            .system(
                                size: 9,
                                weight: .bold
                            )
                        )
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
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
        .accessibilityHint(hint)
        .help(hint)
    }

    // MARK: - Station Row

    private func recentStationRow(
        _ station: RadioStation
    ) -> some View {
        HStack(spacing: 9) {
            stationButton(station)

            Spacer()

            FavoriteButton(station: station)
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

    // MARK: - Actions

    private func select(
        _ station: RadioStation
    ) {
        appState.play(station)
    }

    private func isCurrent(
        _ station: RadioStation
    ) -> Bool {
        appState.player.currentStation?.id == station.id
    }

}
