//
//  StationEditorView.swift
//  MacRadio
//

import SwiftUI

struct StationEditorView: View {

    enum Mode {
        case add
        case edit(RadioStation)

        var title: String {
            switch self {
            case .add:
                return "Add Station"
            case .edit:
                return "Edit Station"
            }
        }

        var actionTitle: String {
            switch self {
            case .add:
                return "Add"
            case .edit:
                return "Save"
            }
        }

        var station: RadioStation? {
            switch self {
            case .add:
                return nil
            case .edit(let station):
                return station
            }
        }
    }

    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    let mode: Mode

    @State private var name = ""
    @State private var streamURL = ""
    @State private var artworkURL = ""

    @State private var validationMessage: String?

    var body: some View {
        Form {
            Section {
                TextField(
                    "Name",
                    text: $name
                )

                TextField(
                    "Stream URL",
                    text: $streamURL
                )

                TextField(
                    "Logo URL",
                    text: $artworkURL
                )
            } header: {
                Text(mode.title)
            } footer: {
                Text("Name and Stream URL are required.")
            }

            if let validationMessage {
                Section {
                    Text(validationMessage)
                        .foregroundStyle(.red)
                }
            }
        }
        .formStyle(.grouped)
        .frame(
            width: 420,
            height: 250
        )
        .toolbar {
            ToolbarItemGroup {
                Button("Cancel") {
                    dismiss()
                }

                Button(mode.actionTitle) {
                    save()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(!canSave)
            }
        }
        .onAppear {
            loadStation()
        }
    }

    // MARK: - Validation

    private var canSave: Bool {
        !name.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty
        && validURL(from: streamURL) != nil
    }

    private func validURL(
        from string: String
    ) -> URL? {
        let value = string.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard let url = URL(
            string: value
        ) else {
            return nil
        }

        guard let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else {
            return nil
        }

        guard url.host != nil else {
            return nil
        }

        return url
    }

    // MARK: - Editing

    private func loadStation() {
        guard let station = mode.station else {
            return
        }

        name = station.name
        streamURL = station.streamURL.absoluteString
        artworkURL = station.artworkURL?.absoluteString ?? ""
    }

    // MARK: - Save

    private func save() {
        validationMessage = nil

        let trimmedName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmedName.isEmpty else {
            validationMessage = "Enter a station name."
            return
        }

        guard let streamURL = validURL(
            from: streamURL
        ) else {
            validationMessage = "Enter a valid HTTP or HTTPS stream URL."
            return
        }

        let trimmedArtworkURL = artworkURL.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let artworkURL = trimmedArtworkURL.isEmpty
            ? nil
            : validURL(from: trimmedArtworkURL)

        switch mode {
        case .add:
            let station = RadioStation(
                name: trimmedName,
                streamURL: streamURL,
                artworkURL: artworkURL
            )

            guard appState.stationManager.addStation(
                station
            ) else {
                validationMessage = "This station already exists."
                return
            }

        case .edit(let existingStation):
            let station = RadioStation(
                id: existingStation.id,
                name: trimmedName,
                genre: existingStation.genre,
                streamURL: streamURL,
                artworkURL: artworkURL,
                country: existingStation.country,
                tags: existingStation.tags,
                isFavorite: existingStation.isFavorite
            )

            guard appState.stationManager.updateStation(
                station
            ) else {
                validationMessage = "This station cannot be edited."
                return
            }
        }

        dismiss()
    }
}
