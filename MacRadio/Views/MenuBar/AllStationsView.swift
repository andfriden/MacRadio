//
//  AllStationsView.swift
//  MacRadio
//

import SwiftUI


struct AllStationsView: View {

    @EnvironmentObject var appState: AppState

    @Binding var isPresented: Bool

    @State private var searchText = ""


    private var filteredStations: [RadioStation] {

        let query = searchText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        guard !query.isEmpty else {
            return appState.stationManager.stations
        }

        return appState.stationManager.stations.filter { station in

            let name = station.name.lowercased()
            let genre = station.genre?.lowercased() ?? ""
            let tags = station.tags?
                .map { $0.lowercased() }
                .joined(separator: " ") ?? ""

            return name.contains(query)
                || genre.contains(query)
                || tags.contains(query)
        }
    }


    var body: some View {

        VStack(alignment: .leading, spacing: 10) {

            header
            searchField

            ScrollView {
                stationList
            }
        }
        .padding(14)
        .frame(width: 320, height: 420)
        .background(.ultraThinMaterial)
    }


    private var header: some View {

        HStack(spacing: 9) {

            Button {
                isPresented = false
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 11, weight: .bold))
                    .frame(width: 26, height: 26)
                    .background(
                        Circle()
                            .fill(Color.white.opacity(0.07))
                    )
            }
            .buttonStyle(.plain)
            .help("Back")

            Text("All Stations")
                .font(.system(.headline, design: .rounded).weight(.semibold))

            Spacer()

            Text("\(filteredStations.count)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }


    private var searchField: some View {

        HStack(spacing: 7) {

            Image(systemName: "magnifyingglass")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)

            TextField("Search stations", text: $searchText)
                .textFieldStyle(.plain)

            if !searchText.isEmpty {

                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.055))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.white.opacity(0.05), lineWidth: 1)
        }
    }


    private var stationList: some View {

        LazyVStack(spacing: 4) {

            ForEach(filteredStations) { station in
                stationRow(station)
            }

            if filteredStations.isEmpty {

                Text("No stations found")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)
            }
        }
        .padding(.top, 2)
    }


    private func stationRow(_ station: RadioStation) -> some View {

        HStack(spacing: 9) {

            Button {
                select(station)
            } label: {

                HStack(spacing: 9) {

                    stationArtwork(station)

                    VStack(alignment: .leading, spacing: 2) {

                        HStack(spacing: 5) {

                            if isCurrent(station) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(.green)
                            }

                            Text(station.name)
                                .font(.system(.subheadline, design: .rounded))
                                .lineLimit(1)
                        }

                        if let genre = station.genre {
                            Text(genre)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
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
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(
                    isCurrent(station)
                    ? Color.green.opacity(0.08)
                    : Color.white.opacity(0.035)
                )
        )
    }


    private func stationArtwork(_ station: RadioStation) -> some View {

        Group {

            if let url = station.artworkURL {

                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    stationPlaceholder
                }

            } else {
                stationPlaceholder
            }
        }
        .frame(width: 32, height: 32)
        .clipShape(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
        )
    }


    private var stationPlaceholder: some View {

        Image(systemName: "dot.radiowaves.left.and.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.secondary)
            .frame(width: 32, height: 32)
            .background(Color.white.opacity(0.06))
    }


    private func select(_ station: RadioStation) {

        appState.stationManager.select(station)
        appState.player.play(station: station)
        isPresented = false
    }


    private func isCurrent(_ station: RadioStation) -> Bool {

        appState.player.currentStation?.id == station.id
    }
}
