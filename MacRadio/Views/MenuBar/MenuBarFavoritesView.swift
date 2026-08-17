//
//  MenuBarFavoritesView.swift
//  MacRadio
//

import SwiftUI


struct MenuBarFavoritesView: View {

    @EnvironmentObject var appState: AppState


    var body: some View {

        VStack(alignment: .leading, spacing: 8) {

            sectionHeader("Favorites")

            if appState.stationManager.favoriteStations.isEmpty {

                Text("No favorites")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)

            } else {

                VStack(spacing: 0) {

                    ForEach(appState.stationManager.favoriteStations) { station in

                        Button {

                            appState.stationManager.select(station)
                            appState.player.play(station: station)

                        } label: {

                            HStack(spacing: 10) {

                                Image(systemName: "star.fill")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.green)

                                Text(station.name)
                                    .font(.system(.subheadline, design: .rounded))
                                    .lineLimit(1)

                                Spacer()

                                if appState.player.currentStation?.id == station.id {

                                    Image(systemName: "checkmark")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(.green)
                                }
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 9)
                        }
                        .buttonStyle(.plain)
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
        }
    }


    private func sectionHeader(_ title: String) -> some View {

        Text(title.uppercased())
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .tracking(0.8)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 3)
    }
}
