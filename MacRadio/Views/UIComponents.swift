//
//  UIComponents.swift
//  MacRadio
//

import SwiftUI

extension PlayerState {

    var statusTitle: String {
        switch self {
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

    var statusColor: Color {
        switch self {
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

struct CardBackground: ViewModifier {

    var cornerRadius: CGFloat = 11
    var fillOpacity: Double = 0.055
    var strokeOpacity: Double = 0.045

    func body(
        content: Content
    ) -> some View {
        content
            .background(
                RoundedRectangle(
                    cornerRadius: cornerRadius,
                    style: .continuous
                )
                .fill(
                    Color.white.opacity(fillOpacity)
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: cornerRadius,
                    style: .continuous
                )
                .stroke(
                    Color.white.opacity(strokeOpacity),
                    lineWidth: 1
                )
            }
    }
}

extension View {

    func cardBackground(
        cornerRadius: CGFloat = 11,
        fillOpacity: Double = 0.055,
        strokeOpacity: Double = 0.045
    ) -> some View {
        modifier(
            CardBackground(
                cornerRadius: cornerRadius,
                fillOpacity: fillOpacity,
                strokeOpacity: strokeOpacity
            )
        )
    }
}

struct SectionHeader: View {

    let title: String

    init(
        _ title: String
    ) {
        self.title = title
    }

    var body: some View {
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

struct FavoriteButton: View {

    @EnvironmentObject private var appState: AppState

    let station: RadioStation

    var body: some View {
        let isFavorite = station.isFavorite

        Button {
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
}

struct StationArtworkView: View {

    let station: RadioStation
    let size: CGFloat

    var body: some View {
        Group {
            if let artworkURL = station.artworkURL {
                AsyncImage(url: artworkURL) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    placeholder
                }
            } else {
                placeholder
            }
        }
        .frame(
            width: size,
            height: size
        )
        .clipShape(
            RoundedRectangle(
                cornerRadius: 7,
                style: .continuous
            )
        )
        .accessibilityHidden(true)
    }

    private var placeholder: some View {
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
            width: size,
            height: size
        )
        .background(
            Color.white.opacity(0.06)
        )
    }
}
