//
//  StationManagementView.swift
//  MacRadio
//

import SwiftUI

struct StationManagementView: View {
    @EnvironmentObject private var appState: AppState

    @State private var editingStation: RadioStation?
    @State private var isAddingStation = false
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
            isPresented: $isAddingStation
        ) {
            StationEditorView(
                mode: .add
            )
            .environmentObject(appState)
        }
        .sheet(
            item: $editingStation
        ) { station in
            StationEditorView(
                mode: .edit(station)
            )
            .environmentObject(appState)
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
                isAddingStation = true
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
                    editingStation = station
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
                isAddingStation = true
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
