//
//  MenuBarFavoritesView.swift
//  MacRadio
//

import SwiftUI

struct MenuBarFavoritesView: View {
    @EnvironmentObject private var appState: AppState

    private var favoriteStations: [RadioStation] {
        appState.stationManager.favoriteStations
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("Favorites")

            if favoriteStations.isEmpty {
                emptyState
            } else {
                favoritesList
            }
        }
    }

    // MARK: - Favorites List

    private var favoritesList: some View {
        VStack(spacing: 0) {
            ForEach(favoriteStations) { station in
                favoriteRow(station)
            }
        }
        .background(
            RoundedRectangle(
                cornerRadius: 11,
                style: .continuous
            )
            .fill(Color.white.opacity(0.055))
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

    private func favoriteRow(
        _ station: RadioStation
    ) -> some View {
        let isCurrent =
            appState.player.currentStation?.id == station.id

        return Button {
            select(station)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "star.fill")
                    .font(
                        .system(
                            size: 12,
                            weight: .semibold
                        )
                    )
                    .foregroundStyle(.green)
                    .accessibilityHidden(true)

                Text(station.name)
                    .font(
                        .system(
                            .subheadline,
                            design: .rounded
                        )
                    )
                    .lineLimit(1)

                Spacer()

                if isCurrent {
                    Image(systemName: "checkmark")
                        .font(
                            .system(
                                size: 11,
                                weight: .bold
                            )
                        )
                        .foregroundStyle(.green)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 9)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(station.name)
        .accessibilityValue(
            isCurrent
                ? "Current station"
                : ""
        )
        .accessibilityHint("Play station")
        .help("Play \(station.name)")
    }

    // MARK: - Empty State

    private var emptyState: some View {
        Text("No favorites")
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.vertical, 4)
    }

    // MARK: - Actions

    private func select(
        _ station: RadioStation
    ) {
        appState.stationManager.select(station)
        appState.player.play(station: station)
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
