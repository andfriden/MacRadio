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

    @State private var editorMode: EditorMode?
    @State private var stationToDelete: RadioStation?

    private var userStations: [RadioStation] {
        appState.stationManager.userStations
    }

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: 16
        ) {
            header

            if userStations.isEmpty {
                emptyState
            } else {
                stationList
            }

            Spacer()
        }
        .padding()
        .sheet(
            item: $editorMode
        ) { mode in
            switch mode {
            case .add:
                StationEditorView(
                    mode: .add
                )
                .environmentObject(appState)

            case .edit(let station):
                StationEditorView(
                    mode: .edit(station)
                )
                .environmentObject(appState)
            }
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

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("Stations")
                .font(
                    .system(
                        .title2,
                        design: .rounded
                    )
                    .weight(.semibold)
                )

            Spacer()

            Button {
                editorMode = .add
            } label: {
                Label(
                    "Add Station",
                    systemImage: "plus"
                )
            }
        }
    }

    // MARK: - Station List

    private var stationList: some View {
        List {
            ForEach(userStations) { station in
                stationRow(station)
            }
        }
        .listStyle(.inset)
    }

    private func stationRow(
        _ station: RadioStation
    ) -> some View {
        HStack(spacing: 12) {
            stationArtwork(station)

            VStack(
                alignment: .leading,
                spacing: 3
            ) {
                Text(station.name)
                    .font(.headline)

                Text(station.streamURL.absoluteString)
                    .font(.caption)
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
            }
            .menuStyle(.borderlessButton)
        }
        .padding(.vertical, 4)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        ContentUnavailableView {
            Label(
                "No User Stations",
                systemImage: "radio"
            )
        } description: {
            Text(
                "Add your own radio stations to use them in MacRadio."
            )
        } actions: {
            Button("Add Station") {
                editorMode = .add
            }
        }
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
            width: 40,
            height: 40
        )
        .clipShape(
            RoundedRectangle(
                cornerRadius: 8,
                style: .continuous
            )
        )
    }

    private var stationPlaceholder: some View {
        Image(
            systemName:
                "dot.radiowaves.left.and.right"
        )
        .font(
            .system(
                size: 15,
                weight: .semibold
            )
        )
        .foregroundStyle(.secondary)
        .frame(
            width: 40,
            height: 40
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

        _ = appState.stationManager.deleteStation(
            station
        )

        stationToDelete = nil
    }
}
