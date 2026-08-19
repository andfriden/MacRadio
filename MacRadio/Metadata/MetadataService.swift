//
//  MetadataService.swift
//  MacRadio
//

import Foundation
import Combine

@MainActor
final class MetadataService: ObservableObject {

    @Published var currentTrack: Track?

    private let metadataReader = ICYMetadataReader()
    private let artworkService: ArtworkService

    private var artworkTask: Task<Void, Never>?
    private var artworkRequestID = UUID()

    init(
        artworkService: ArtworkService
    ) {
        self.artworkService = artworkService
    }

    // MARK: - Start

    func start(
        url: URL
    ) {
        cancelArtworkTask()
        invalidateArtworkRequest()

        currentTrack = nil
        artworkService.load(from: nil)

        metadataReader.onMetadataUpdate = { [weak self] streamTitle in
            self?.handleMetadata(streamTitle)
        }

        metadataReader.start(
            url: url
        )
    }

    // MARK: - Stop

    func stop() {
        metadataReader.stop()

        cancelArtworkTask()
        invalidateArtworkRequest()

        currentTrack = nil
        artworkService.load(from: nil)
    }

    // MARK: - Metadata

    private func handleMetadata(
        _ streamTitle: String
    ) {
        guard let track = parseTrack(
            from: streamTitle
        ) else {
            return
        }

        guard track != currentTrack else {
            return
        }

        cancelArtworkTask()

        let requestID = UUID()
        artworkRequestID = requestID

        currentTrack = track

        artworkTask = Task { [weak self] in
            guard let self else {
                return
            }

            let artworkURL = await artworkService.artwork(
                for: track
            )

            guard !Task.isCancelled else {
                return
            }

            guard artworkRequestID == requestID else {
                return
            }

            artworkService.load(
                from: artworkURL
            )

            currentTrack = Track(
                artist: track.artist,
                title: track.title,
                artworkURL: artworkURL
            )

            artworkTask = nil
        }
    }

    // MARK: - Track Parsing

    private func parseTrack(
        from streamTitle: String
    ) -> Track? {
        let normalized = streamTitle
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        guard !normalized.isEmpty else {
            return nil
        }

        let parts = normalized
            .split(
                separator: "-",
                maxSplits: 1,
                omittingEmptySubsequences: true
            )
            .map {
                $0.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
            }

        guard parts.count == 2 else {
            return nil
        }

        let artist = parts[0]
        let title = parts[1]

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

    private func invalidateArtworkRequest() {
        artworkRequestID = UUID()
    }
}
