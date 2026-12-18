//
//  AllStationsView.swift
//  MacRadio
//

import SwiftUI

enum StationSearchFilter {

    static func matches(
        _ station: RadioStation,
        query: String
    ) -> Bool {
        let normalizedQuery = query
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            .lowercased()

        guard !normalizedQuery.isEmpty else {
            return true
        }

        if station.name
            .lowercased()
            .contains(normalizedQuery) {
            return true
        }

        if station.genre?
            .lowercased()
            .contains(normalizedQuery) == true {
            return true
        }

        return station.tags.contains {
            $0.lowercased()
                .contains(normalizedQuery)
        }
    }
}

struct AllStationsView: View {
    @EnvironmentObject private var appState: AppState
    @Binding var isPresented: Bool

    @State private var searchText = ""

    private var filteredStations: [RadioStation] {
        let query = normalizedSearchText

        guard !query.isEmpty else {
            return appState.stationManager.stations
        }

        return appState.stationManager.stations.filter { station in
            StationSearchFilter.matches(
                station,
                query: query
            )
        }
    }

    private var normalizedSearchText: String {
        searchText
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            .lowercased()
    }

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: 10
        ) {
            header
            searchField

            ScrollView {
                stationList
            }
        }
        .padding(14)
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .topLeading
        )
        .background(.ultraThinMaterial)
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 9) {
            backButton

            Text("All Stations")
                .font(
                    .system(
                        .headline,
                        design: .rounded
                    )
                    .weight(.semibold)
                )

            Spacer()

            Text(
                filteredStations.count,
                format: .number
            )
            .font(
                .caption.monospacedDigit()
            )
            .foregroundStyle(.secondary)
            .accessibilityLabel(
                "\(filteredStations.count) stations"
            )
        }
    }

    private var backButton: some View {
        Button {
            isPresented = false
        } label: {
            Image(systemName: "chevron.left")
                .font(
                    .system(
                        size: 11,
                        weight: .bold
                    )
                )
                .frame(
                    width: 26,
                    height: 26
                )
                .background(
                    Circle()
                        .fill(
                            Color.white.opacity(0.07)
                        )
                )
                .accessibilityHidden(true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back")
        .help("Back")
    }

    // MARK: - Search

    private var searchField: some View {
        HStack(spacing: 7) {
            Image(systemName: "magnifyingglass")
                .font(
                    .system(
                        size: 11,
                        weight: .semibold
                    )
                )
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            TextField(
                "Search stations",
                text: $searchText
            )
            .textFieldStyle(.plain)
            .accessibilityLabel("Search stations")

            clearSearchButton
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(searchBackground)
    }

    @ViewBuilder
    private var clearSearchButton: some View {
        if !searchText.isEmpty {
            Button {
                searchText = ""
            } label: {
                Image(
                    systemName:
                        "xmark.circle.fill"
                )
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Clear search")
            .help("Clear search")
        }
    }

    private var searchBackground: some View {
        RoundedRectangle(
            cornerRadius: 10,
            style: .continuous
        )
        .fill(
            Color.white.opacity(0.055)
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: 10,
                style: .continuous
            )
            .stroke(
                Color.white.opacity(0.05),
                lineWidth: 1
            )
        }
    }

    // MARK: - Station List

    private var stationList: some View {
        LazyVStack(spacing: 4) {
            ForEach(
                filteredStations
            ) { station in
                stationRow(station)
            }

            emptySearchState
        }
        .padding(.top, 2)
    }

    @ViewBuilder
    private var emptySearchState: some View {
        if filteredStations.isEmpty {
            VStack(spacing: 6) {
                Text("No stations found")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if normalizedSearchText.isEmpty,
                   appState.stationManager.stations.isEmpty,
                   let errorMessage =
                    appState.stationManager.errorMessage {
                    Text(errorMessage)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(
                            horizontal: false,
                            vertical: true
                        )
                        .padding(.horizontal, 8)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 24)
        }
    }

    // MARK: - Station Row

    private func stationRow(
        _ station: RadioStation
    ) -> some View {
        HStack(spacing: 9) {
            stationButton(station)

            Spacer()

            favoriteButton(station)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(
            stationRowBackground(
                isCurrent: isCurrent(station)
            )
        )
    }

    private func stationButton(
        _ station: RadioStation
    ) -> some View {
        let current = isCurrent(station)

        return Button {
            select(station)
        } label: {
            HStack(spacing: 9) {
                stationArtwork(station)
                stationInfo(
                    station,
                    isCurrent: current
                )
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

    private func stationInfo(
        _ station: RadioStation,
        isCurrent: Bool
    ) -> some View {
        VStack(
            alignment: .leading,
            spacing: 2
        ) {
            HStack(spacing: 5) {
                if isCurrent {
                    Image(
                        systemName:
                            "checkmark.circle.fill"
                    )
                    .font(
                        .system(
                            size: 11,
                            weight: .bold
                        )
                    )
                    .foregroundStyle(.green)
                    .accessibilityHidden(true)
                }

                Text(station.name)
                    .font(
                        .system(
                            .subheadline,
                            design: .rounded
                        )
                    )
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
                systemName: isFavorite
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

    private func stationRowBackground(
        isCurrent: Bool
    ) -> some ShapeStyle {
        isCurrent
            ? AnyShapeStyle(
                Color.green.opacity(0.08)
            )
            : AnyShapeStyle(
                Color.white.opacity(0.035)
            )
    }

    // MARK: - Station Artwork

    private func stationArtwork(
        _ station: RadioStation
    ) -> some View {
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
        .frame(
            width: 32,
            height: 32
        )
        .clipShape(
            RoundedRectangle(
                cornerRadius: 7,
                style: .continuous
            )
        )
        .accessibilityHidden(true)
    }

    private var stationPlaceholder: some View {
        Image(
            systemName:
                "dot.radiowaves.left.and.right"
        )
        .font(
            .system(
                size: 13,
                weight: .semibold
            )
        )
        .foregroundStyle(.secondary)
        .frame(
            width: 32,
            height: 32
        )
        .background(
            Color.white.opacity(0.06)
        )
    }

    // MARK: - Actions

    private func select(
        _ station: RadioStation
    ) {
        appState.stationManager.select(station)
        appState.player.play(station: station)
        isPresented = false
    }

    private func isCurrent(
        _ station: RadioStation
    ) -> Bool {
        appState.player.currentStation?.id == station.id
    }
}
