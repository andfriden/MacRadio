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
    private var artworkRequestID = UUID()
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
        invalidateArtworkRequest()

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
        invalidateArtworkRequest()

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

        guard let track = parseTrack(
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

        let requestID = UUID()
        artworkRequestID = requestID

        currentTrack = track

        let service = artworkService

        artworkTask = Task { [weak self] in
            let artworkURL = await service.artwork(
                for: track
            )

            guard !Task.isCancelled,
                  let self,
                  self.artworkRequestID == requestID else {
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
        invalidateArtworkRequest()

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

        if let split = splitArtistTitle(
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

    // MARK: - Artist / Title Splitting

    /// Splits "Artist - Title", tolerating hyphens inside the artist name
    /// (e.g. "Jean-Michel Jarre - Oxygène").
    /// Prefers a dash surrounded by whitespace, then an unspaced en/em dash,
    /// then a bare hyphen as a last resort.
    private func splitArtistTitle(
        from streamTitle: String
    ) -> (artist: String, title: String)? {
        let spacedSeparatorPattern = #"\s[-–—]\s"#
        let bareDashPattern = #"[-–—]"#

        let range: Range<String.Index>

        if let match = streamTitle.range(
            of: spacedSeparatorPattern,
            options: .regularExpression
        ) {
            range = match
        } else if let match = streamTitle.range(
            of: bareDashPattern,
            options: .regularExpression
        ) {
            range = match
        } else {
            return nil
        }

        let artist = streamTitle[..<range.lowerBound]
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        let title = streamTitle[range.upperBound...]
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        return (artist, title)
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
