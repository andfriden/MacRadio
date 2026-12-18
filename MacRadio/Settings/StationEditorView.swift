//
//  StationEditorView.swift
//  MacRadio
//

import SwiftUI

enum StationInputValidationError: LocalizedError, Equatable {
    case invalidWebsiteURL
    case invalidLogoURL

    var errorDescription: String? {
        switch self {
        case .invalidWebsiteURL:
            return "Enter a valid HTTP or HTTPS Website URL."

        case .invalidLogoURL:
            return "Enter a valid HTTP or HTTPS Logo URL."
        }
    }
}

enum StationInputValidator {

    static func validURL(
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

        guard let host = url.host,
              !host.isEmpty else {
            return nil
        }

        return url
    }

    static func optionalURL(
        from string: String,
        invalidError: StationInputValidationError
    ) -> Result<
        URL?,
        StationInputValidationError
    > {
        let trimmed = string.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmed.isEmpty else {
            return .success(nil)
        }

        guard let url = validURL(
            from: trimmed
        ) else {
            return .failure(invalidError)
        }

        return .success(url)
    }

    static func canSave(
        name: String,
        streamURL: String
    ) -> Bool {
        let trimmedName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        return !trimmedName.isEmpty
            && validURL(from: streamURL) != nil
    }
}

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

    let mode: Mode
    let onClose: () -> Void

    @State private var name = ""
    @State private var genre = ""
    @State private var description = ""
    @State private var streamURL = ""
    @State private var artworkURL = ""
    @State private var websiteURL = ""

    @State private var isDetecting = false
    @State private var detectionMessage: String?
    @State private var validationMessage: String?

    @StateObject private var metadataReader =
        ICYMetadataReader()

    var body: some View {
        VStack(spacing: 0) {
            header

            Divider()
                .opacity(0.3)

            ScrollView {
                VStack(
                    alignment: .leading,
                    spacing: 12
                ) {
                    requiredFieldsSection
                    optionalFieldsSection

                    if let validationMessage {
                        Text(validationMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .accessibilityLabel(
                                "Error: \(validationMessage)"
                            )
                    }
                }
                .padding(12)
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
            }
        }
        .onAppear {
            loadStation()
        }
        .onDisappear {
            metadataReader.stop()
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            Button("Cancel") {
                metadataReader.stop()
                onClose()
            }
            .buttonStyle(.plain)
            .font(
                .system(
                    .caption,
                    design: .rounded
                )
            )
            .foregroundStyle(.secondary)

            Spacer()

            Text(mode.title)
                .font(
                    .system(
                        .subheadline,
                        design: .rounded
                    )
                    .weight(.semibold)
                )

            Spacer()

            Button(mode.actionTitle) {
                save()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .disabled(!canSave)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    // MARK: - Fields

    private var requiredFieldsSection: some View {
        VStack(
            alignment: .leading,
            spacing: 10
        ) {
            field(
                "Name",
                text: $name
            )

            streamSection

            Text("Name and Stream URL are required.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private var optionalFieldsSection: some View {
        VStack(
            alignment: .leading,
            spacing: 10
        ) {
            field(
                "Genre",
                text: $genre
            )

            field(
                "Description",
                text: $description
            )

            field(
                "Website URL",
                text: $websiteURL
            )

            field(
                "Logo URL",
                text: $artworkURL
            )
        }
    }

    private var streamSection: some View {
        VStack(
            alignment: .leading,
            spacing: 8
        ) {
            field(
                "Stream URL",
                text: $streamURL
            )

            Button {
                detectStation()
            } label: {
                if isDetecting {
                    HStack(spacing: 6) {
                        ProgressView()
                            .controlSize(.small)

                        Text("Detecting…")
                    }
                } else {
                    Label(
                        "Detect",
                        systemImage: "wand.and.stars"
                    )
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .disabled(
                isDetecting
                || StationInputValidator
                    .validURL(
                        from: streamURL
                    ) == nil
            )
            .accessibilityLabel(
                isDetecting
                    ? "Detecting station information"
                    : "Detect station information"
            )
            .help("Detect station information")

            if let detectionMessage {
                Text(detectionMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(
                        "Detection result: \(detectionMessage)"
                    )
            }
        }
    }

    private func field(
        _ title: String,
        text: Binding<String>
    ) -> some View {
        VStack(
            alignment: .leading,
            spacing: 4
        ) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            TextField(
                title,
                text: text
            )
            .textFieldStyle(.plain)
            .accessibilityLabel(title)
            .font(
                .system(
                    .subheadline,
                    design: .rounded
                )
            )
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(
                    cornerRadius: 8,
                    style: .continuous
                )
                .fill(
                    Color.white.opacity(0.055)
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: 8,
                    style: .continuous
                )
                .stroke(
                    Color.white.opacity(0.05),
                    lineWidth: 1
                )
            }
        }
    }

    // MARK: - Validation

    private var canSave: Bool {
        StationInputValidator.canSave(
            name: name,
            streamURL: streamURL
        )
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
        guard let url = StationInputValidator.validURL(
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
            DispatchQueue.main.async {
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
    }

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

        guard let streamURL = StationInputValidator.validURL(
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

        let artworkURLValue: URL?

        switch StationInputValidator.optionalURL(
            from: trimmedArtworkURL,
            invalidError: .invalidLogoURL
        ) {
        case .success(let url):
            artworkURLValue = url

        case .failure(let error):
            validationMessage =
                error.errorDescription
            return
        }

        let websiteURLValue: URL?

        switch StationInputValidator.optionalURL(
            from: trimmedWebsiteURL,
            invalidError: .invalidWebsiteURL
        ) {
        case .success(let url):
            websiteURLValue = url

        case .failure(let error):
            validationMessage =
                error.errorDescription
            return
        }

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

            if let error = appState.stationManager.addStation(
                station
            ) {
                validationMessage =
                    error.errorDescription
                    ?? "Could not add station."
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

            if let error = appState.stationManager.updateStation(
                station
            ) {
                validationMessage =
                    error.errorDescription
                    ?? "This station cannot be edited."
                return
            }

            if appState.player.currentStation?.id == station.id {
                appState.player.currentStation = station

                if existingStation.streamURL != station.streamURL {
                    switch appState.player.state {
                    case .playing,
                         .buffering,
                         .reconnecting,
                         .connecting:
                        appState.player.play(
                            station: station
                        )

                    case .paused,
                         .failed,
                         .stopped:
                        break
                    }
                }
            }
        }

        metadataReader.stop()
        onClose()
    }
}
