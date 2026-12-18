//
//  StationManagementView.swift
//  MacRadio
//

import SwiftUI

struct StationManagementView: View {

    private enum EditorMode: Identifiable {
        case add
        case edit(RadioStation)

        var id: String {
            switch self {
            case .add:
                return "add"
            case .edit(let station):
                return station.id.uuidString
            }
        }
    }

    @EnvironmentObject private var appState: AppState

    @Binding var isEditing: Bool

    @State private var editorMode: EditorMode?
    @State private var stationToDelete: RadioStation?

    private var userStations: [RadioStation] {
        appState.stationManager.userStations
    }

    var body: some View {
        Group {
            if let editorMode {
                editorView(
                    for: editorMode
                )
            } else {
                managementContent
            }
        }
        .onAppear {
            isEditing = editorMode != nil
        }
        .onChange(of: editorMode?.id) { _, _ in
            isEditing = editorMode != nil
        }
        .confirmationDialog(
            "Delete Station?",
            isPresented: deleteConfirmationBinding,
            titleVisibility: .visible
        ) {
            Button(
                "Delete",
                role: .destructive
            ) {
                deleteSelectedStation()
            }

            Button(
                "Cancel",
                role: .cancel
            ) {
                stationToDelete = nil
            }
        } message: {
            if let station = stationToDelete {
                Text(
                    "“\(station.name)” will be removed from your stations."
                )
            }
        }
    }

    // MARK: - Management

    private var managementContent: some View {
        VStack(
            alignment: .leading,
            spacing: 10
        ) {
            if let errorMessage =
                appState.stationManager.errorMessage {
                errorBanner(
                    errorMessage
                )
            }

            header

            if userStations.isEmpty {
                emptyState
            } else {
                stationList
            }
        }
    }

    private func errorBanner(
        _ message: String
    ) -> some View {
        HStack(
            alignment: .top,
            spacing: 8
        ) {
            Image(
                systemName:
                    "exclamationmark.triangle.fill"
            )
            .font(.caption)
            .foregroundStyle(.yellow)
            .accessibilityHidden(true)

            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(
                    horizontal: false,
                    vertical: true
                )

            Spacer(minLength: 0)

            Button {
                appState.stationManager.clearError()
            } label: {
                Image(systemName: "xmark")
                    .font(
                        .system(
                            size: 9,
                            weight: .bold
                        )
                    )
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss error")
            .help("Dismiss")
        }
        .padding(10)
        .background(
            RoundedRectangle(
                cornerRadius: 11,
                style: .continuous
            )
            .fill(
                Color.yellow.opacity(0.08)
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: 11,
                style: .continuous
            )
            .stroke(
                Color.yellow.opacity(0.12),
                lineWidth: 1
            )
        }
    }

    private var header: some View {
        HStack {
            Text("Your Stations")
                .font(
                    .system(
                        size: 11,
                        weight: .bold,
                        design: .rounded
                    )
                )
                .tracking(0.8)
                .foregroundStyle(.secondary)

            Spacer()

            Button {
                editorMode = .add
            } label: {
                Label(
                    "Add",
                    systemImage: "plus"
                )
                .font(
                    .system(
                        .caption,
                        design: .rounded
                    )
                )
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }

    // MARK: - Editor

    @ViewBuilder
    private func editorView(
        for mode: EditorMode
    ) -> some View {
        switch mode {
        case .add:
            StationEditorView(
                mode: .add
            ) {
                editorMode = nil
            }
            .environmentObject(appState)

        case .edit(let station):
            StationEditorView(
                mode: .edit(station)
            ) {
                editorMode = nil
            }
            .environmentObject(appState)
        }
    }

    // MARK: - Station List

    private var stationList: some View {
        VStack(spacing: 6) {
            ForEach(userStations) { station in
                stationRow(station)
            }
        }
    }

    private func stationRow(
        _ station: RadioStation
    ) -> some View {
        HStack(spacing: 10) {
            stationArtwork(station)

            VStack(
                alignment: .leading,
                spacing: 2
            ) {
                Text(station.name)
                    .font(
                        .system(
                            .subheadline,
                            design: .rounded
                        )
                        .weight(.semibold)
                    )
                    .lineLimit(1)

                Text(station.streamURL.absoluteString)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            Menu {
                Button("Edit") {
                    editorMode = .edit(station)
                }

                Button(
                    "Delete",
                    role: .destructive
                ) {
                    stationToDelete = station
                }
            } label: {
                Image(
                    systemName: "ellipsis.circle"
                )
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .accessibilityLabel(
                "Actions for \(station.name)"
            )
            .help("Station actions")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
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

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "radio")
                .font(.title3)
                .foregroundStyle(.secondary)

            Text("No User Stations")
                .font(
                    .system(
                        .subheadline,
                        design: .rounded
                    )
                    .weight(.semibold)
                )

            Text(
                "Add your own radio stations to use them in MacRadio."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)

            Button("Add Station") {
                editorMode = .add
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .frame(
            maxWidth: .infinity
        )
        .padding(.vertical, 18)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(
                cornerRadius: 11,
                style: .continuous
            )
            .fill(
                Color.white.opacity(0.035)
            )
        )
    }

    // MARK: - Artwork

    private func stationArtwork(
        _ station: RadioStation
    ) -> some View {
        Group {
            if let artworkURL = station.artworkURL {
                AsyncImage(url: artworkURL) { image in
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
            width: 34,
            height: 34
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
            width: 34,
            height: 34
        )
        .background(
            Color.secondary.opacity(0.12)
        )
    }

    // MARK: - Delete

    private var deleteConfirmationBinding: Binding<Bool> {
        Binding(
            get: {
                stationToDelete != nil
            },
            set: { isPresented in
                if !isPresented {
                    stationToDelete = nil
                }
            }
        )
    }

    private func deleteSelectedStation() {
        guard let station = stationToDelete else {
            return
        }

        let wasCurrentStation =
            appState.player.currentStation?.id
                == station.id

        if appState.stationManager.deleteStation(
            station
        ) == nil,
        wasCurrentStation {
            appState.player.stop()
        }

        stationToDelete = nil
    }
}
