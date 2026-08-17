//
//  MenuBarStationListView.swift
//  MacRadio
//

import SwiftUI


struct MenuBarStationListView: View {

    @EnvironmentObject var appState: AppState

    @State private var showingAllStations = false


    var body: some View {

        if showingAllStations {

            AllStationsView(isPresented: $showingAllStations)

        } else {

            recentStationsView
        }
    }


    private var recentStationsView: some View {

        VStack(alignment: .leading, spacing: 8) {

            sectionHeader("Recent Stations")

            if appState.stationManager.recentStations.isEmpty {

                Text("No recent stations")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)

            } else {

                VStack(spacing: 0) {

                    ForEach(appState.stationManager.recentStations) { station in

                        recentStationRow(station)

                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Color.white.opacity(0.055))
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .stroke(Color.white.opacity(0.045), lineWidth: 1)
                }
            }

            Button {

                showingAllStations = true

            } label: {

                HStack(spacing: 10) {

                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)

                    Text("All Stations")
                        .font(.system(.subheadline, design: .rounded))

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Color.white.opacity(0.045))
                )
            }
            .buttonStyle(.plain)
        }
    }


    private func sectionHeader(_ title: String) -> some View {

        Text(title.uppercased())
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .tracking(0.8)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 3)
    }


    private func recentStationRow(_ station: RadioStation) -> some View {

        HStack(spacing: 9) {

            Button {

                select(station)

            } label: {

                HStack(spacing: 9) {

                    Image(
                        systemName: isCurrent(station)
                        ? "checkmark.circle.fill"
                        : "clock"
                    )
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(
                        isCurrent(station)
                        ? .green
                        : .secondary
                    )
                    .frame(width: 18)

                    Text(station.name)
                        .font(.system(.subheadline, design: .rounded))
                        .lineLimit(1)
                }
            }
            .buttonStyle(.plain)

            Spacer()

            Button {

                appState.stationManager.toggleFavorite(station)

            } label: {

                Image(
                    systemName: station.isFavorite
                    ? "star.fill"
                    : "star"
                )
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(
                    station.isFavorite
                    ? .yellow
                    : .secondary
                )
            }
            .buttonStyle(.plain)
            .help(
                station.isFavorite
                ? "Remove from favorites"
                : "Add to favorites"
            )
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
    }


    private func select(_ station: RadioStation) {

        appState.stationManager.select(station)
        appState.player.play(station: station)
    }


    private func isCurrent(_ station: RadioStation) -> Bool {

        appState.player.currentStation?.id == station.id
    }
}
