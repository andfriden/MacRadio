//
//  MetadataService.swift
//  MacRadio
//

import Foundation
import Combine

@MainActor
final class MetadataService: ObservableObject {

    @Published var currentTrack: Track?

    private let metadataReader: ICYMetadataReader
    private let artworkService: ArtworkService

    private var artworkTask: Task<Void, Never>?
    private var metadataGeneration = 0

    init(
        artworkService: ArtworkService,
        metadataReader: ICYMetadataReader? = nil
    ) {
        self.artworkService = artworkService
        self.metadataReader =
            metadataReader ?? ICYMetadataReader()
    }

    // MARK: - Start

    func start(
        url: URL
    ) {
        cancelArtworkTask()

        metadataGeneration += 1
        let generation = metadataGeneration

        currentTrack = nil
        artworkService.load(from: nil)

        metadataReader.onMetadataUpdate = { [weak self] streamTitle in
            Task { @MainActor [weak self] in
                guard let self,
                      self.metadataGeneration == generation else {
                    return
                }

                self.handleMetadata(streamTitle)
            }
        }

        metadataReader.start(
            url: url
        )
    }

    deinit {
        artworkTask?.cancel()

        let reader = metadataReader

        Task { @MainActor in
            reader.onMetadataUpdate = nil
            reader.stop()
        }
    }

    // MARK: - Stop

    func stop() {
        metadataGeneration += 1
        metadataReader.onMetadataUpdate = nil
        metadataReader.stop()

        cancelArtworkTask()

        currentTrack = nil
        artworkService.load(from: nil)
    }

    // MARK: - Metadata

    func handleMetadata(
        _ streamTitle: String
    ) {
        let normalized = streamTitle
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        guard !normalized.isEmpty else {
            clearTrack()
            return
        }

        guard let track = parseNormalizedTrack(
            from: normalized
        ) else {
            return
        }

        if let currentTrack,
           track.artist == currentTrack.artist,
           track.title == currentTrack.title {
            return
        }

        cancelArtworkTask()

        currentTrack = track

        let service = artworkService

        artworkTask = Task { [weak self] in
            let artworkURL = await service.artwork(
                for: track
            )

            guard !Task.isCancelled,
                  let self else {
                return
            }

            self.artworkService.load(
                from: artworkURL
            )

            self.currentTrack = Track(
                artist: track.artist,
                title: track.title,
                artworkURL: artworkURL
            )

            self.artworkTask = nil
        }
    }

    private func clearTrack() {
        guard currentTrack != nil else {
            return
        }

        cancelArtworkTask()

        currentTrack = nil
        artworkService.load(
            from: nil
        )
    }

    // MARK: - Track Parsing

    func parseTrack(
        from streamTitle: String
    ) -> Track? {
        let normalized = streamTitle
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        guard !normalized.isEmpty else {
            return nil
        }

        return parseNormalizedTrack(
            from: normalized
        )
    }

    private func parseNormalizedTrack(
        from normalized: String
    ) -> Track? {
        if let split = StreamTitleParser.splitArtistTitle(
            from: normalized
        ) {
            let artist = split.artist
            let title = split.title

            guard isValidMetadataValue(artist),
                  isValidMetadataValue(title) else {
                return nil
            }

            return Track(
                artist: artist,
                title: title,
                artworkURL: nil
            )
        }

        guard isValidMetadataValue(
            normalized
        ) else {
            return nil
        }

        return Track(
            artist: "",
            title: normalized,
            artworkURL: nil
        )
    }

    // MARK: - Validation

    private func isValidMetadataValue(
        _ value: String
    ) -> Bool {
        let normalized = value
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            .lowercased()

        guard !normalized.isEmpty else {
            return false
        }

        switch normalized {
        case "-",
             "—",
             "–",
             "n/a",
             "na",
             "unknown",
             "unk",
             "none":
            return false

        default:
            return true
        }
    }

    // MARK: - Artwork Task

    private func cancelArtworkTask() {
        artworkTask?.cancel()
        artworkTask = nil
    }
}
