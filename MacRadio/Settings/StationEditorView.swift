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
    @State private var genre = ""
    @State private var description = ""
    @State private var streamURL = ""
    @State private var artworkURL = ""
    @State private var websiteURL = ""

    @State private var isDetecting = false
    @State private var detectionMessage: String?
    @State private var validationMessage: String?

    private let metadataReader = ICYMetadataReader()

    var body: some View {
        Form {
            Section {
                TextField(
                    "Name",
                    text: $name
                )

                TextField(
                    "Genre",
                    text: $genre
                )

                TextField(
                    "Description",
                    text: $description
                )

                TextField(
                    "Website URL",
                    text: $websiteURL
                )

                TextField(
                    "Logo URL",
                    text: $artworkURL
                )
            } header: {
                Text(mode.title)
            } footer: {
                Text(
                    "Name and Stream URL are required."
                )
            }

            Section("Stream") {
                HStack(spacing: 8) {
                    TextField(
                        "Stream URL",
                        text: $streamURL
                    )

                    Button {
                        detectStation()
                    } label: {
                        if isDetecting {
                            ProgressView()
                                .controlSize(.small)

                            Text("Detecting…")
                        } else {
                            Label(
                                "Detect",
                                systemImage: "wand.and.stars"
                            )
                        }
                    }
                    .disabled(
                        isDetecting
                        || validURL(from: streamURL) == nil
                    )
                }

                if let detectionMessage {
                    Text(detectionMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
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
            width: 520,
            height: 410
        )
        .toolbar {
            ToolbarItemGroup {
                Button("Cancel") {
                    metadataReader.stop()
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
        .onDisappear {
            metadataReader.stop()
        }
    }

    // MARK: - Validation

    private var canSave: Bool {
        let trimmedName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        return !trimmedName.isEmpty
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
        genre = station.genre ?? ""
        description = station.description ?? ""
        streamURL = station.streamURL.absoluteString
        artworkURL = station.artworkURL?.absoluteString ?? ""
        websiteURL = station.websiteURL?.absoluteString ?? ""
    }

    // MARK: - Detection

    private func detectStation() {
        guard let url = validURL(
            from: streamURL
        ) else {
            detectionMessage =
                "Enter a valid HTTP or HTTPS stream URL."

            return
        }

        validationMessage = nil
        detectionMessage = "Connecting…"
        isDetecting = true

        metadataReader.probe(
            url: url
        ) { streamInfo in
            isDetecting = false

            guard let streamInfo else {
                detectionMessage =
                    "No ICY station information was found."
                return
            }

            apply(
                streamInfo
            )
        }
    }

    @MainActor
    private func apply(
        _ streamInfo: ICYStreamInfo
    ) {
        if let value = nonEmpty(
            streamInfo.name
        ) {
            name = value
        }

        if let value = nonEmpty(
            streamInfo.genre
        ) {
            genre = value
        }

        if let value = nonEmpty(
            streamInfo.description
        ) {
            description = value
        }

        if let value = streamInfo.websiteURL {
            websiteURL = value.absoluteString
        }

        let detectedFields = [
            streamInfo.name != nil,
            streamInfo.genre != nil,
            streamInfo.description != nil,
            streamInfo.websiteURL != nil
        ]
        .filter { $0 }
        .count

        if detectedFields > 0 {
            detectionMessage =
                "Detected \(detectedFields) station field\(detectedFields == 1 ? "" : "s")."
        } else {
            detectionMessage =
                "The stream responded, but no useful ICY fields were found."
        }
    }

    private func nonEmpty(
        _ value: String?
    ) -> String? {
        guard let value else {
            return nil
        }

        let trimmed = value.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        return trimmed.isEmpty
            ? nil
            : trimmed
    }

    // MARK: - Save

    private func save() {
        validationMessage = nil

        let trimmedName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmedName.isEmpty else {
            validationMessage =
                "Enter a station name."
            return
        }

        guard let streamURL = validURL(
            from: streamURL
        ) else {
            validationMessage =
                "Enter a valid HTTP or HTTPS stream URL."
            return
        }

        let trimmedGenre = genre.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let trimmedDescription =
            description.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        let trimmedArtworkURL =
            artworkURL.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        let trimmedWebsiteURL =
            websiteURL.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        let genreValue = trimmedGenre.isEmpty
            ? nil
            : trimmedGenre

        let descriptionValue =
            trimmedDescription.isEmpty
            ? nil
            : trimmedDescription

        let artworkURLValue =
            trimmedArtworkURL.isEmpty
            ? nil
            : validURL(from: trimmedArtworkURL)

        let websiteURLValue =
            trimmedWebsiteURL.isEmpty
            ? nil
            : validURL(from: trimmedWebsiteURL)

        switch mode {
        case .add:
            let station = RadioStation(
                name: trimmedName,
                genre: genreValue,
                streamURL: streamURL,
                artworkURL: artworkURLValue,
                description: descriptionValue,
                websiteURL: websiteURLValue
            )

            guard appState.stationManager.addStation(
                station
            ) else {
                validationMessage =
                    "This station already exists."
                return
            }

        case .edit(let existingStation):
            let station = RadioStation(
                id: existingStation.id,
                name: trimmedName,
                genre: genreValue,
                streamURL: streamURL,
                artworkURL: artworkURLValue,
                country: existingStation.country,
                tags: existingStation.tags,
                description: descriptionValue,
                websiteURL: websiteURLValue,
                isFavorite: existingStation.isFavorite
            )

            guard appState.stationManager.updateStation(
                station
            ) else {
                validationMessage =
                    "This station cannot be edited."
                return
            }
        }

        metadataReader.stop()
        dismiss()
    }
}
