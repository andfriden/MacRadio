//
//  ArtworkService.swift
//  MacRadio
//

import Foundation
import AppKit
import Combine

final class ArtworkService: ObservableObject {

    @Published var image: NSImage?

    private struct SearchResponse: Decodable {
        let results: [Result]
    }

    private struct Result: Decodable {
        let artistName: String?
        let trackName: String?
        let artworkUrl100: URL?
    }

    private let session: URLSession
    private let imageCache = NSCache<NSURL, NSImage>()

    private var artworkCache: [String: URL] = [:]
    private var imageTask: URLSessionDataTask?
    private var loadID = UUID()

    init(
        session: URLSession = .shared
    ) {
        self.session = session

        imageCache.countLimit = 50
        imageCache.totalCostLimit = 50 * 1024 * 1024
    }

    // MARK: - Artwork Search

    func artwork(
        for track: Track
    ) async -> URL? {
        let artist = normalizedText(track.artist)
        let title = normalizedText(track.title)

        guard !artist.isEmpty,
              !title.isEmpty else {
            return nil
        }

        let key = cacheKey(
            artist: artist,
            title: title
        )

        if let cachedURL = artworkCache[key] {
            return cachedURL
        }

        guard var components = URLComponents(
            string: "https://itunes.apple.com/search"
        ) else {
            return nil
        }

        components.queryItems = [
            URLQueryItem(
                name: "term",
                value: "\(artist) \(title)"
            ),
            URLQueryItem(
                name: "country",
                value: "US"
            ),
            URLQueryItem(
                name: "media",
                value: "music"
            ),
            URLQueryItem(
                name: "entity",
                value: "musicTrack"
            ),
            URLQueryItem(
                name: "limit",
                value: "5"
            )
        ]

        guard let url = components.url else {
            return nil
        }

        do {
            let (data, response) = try await session.data(
                from: url
            )

            guard isSuccessfulResponse(response) else {
                return nil
            }

            let searchResponse = try JSONDecoder().decode(
                SearchResponse.self,
                from: data
            )

            guard let artworkURL = bestMatch(
                results: searchResponse.results,
                artist: artist,
                title: title
            ) else {
                return nil
            }

            let highResolutionURL = makeHighResolutionURL(
                artworkURL
            )

            artworkCache[key] = highResolutionURL

            return highResolutionURL
        } catch {
            guard !isCancellationError(error) else {
                return nil
            }

            print(
                "ARTWORK SEARCH ERROR:",
                error
            )

            return nil
        }
    }

    // MARK: - Image Loading

    func load(
        from url: URL?
    ) {
        cancelImageTask()

        let currentLoadID = UUID()
        loadID = currentLoadID

        guard let url else {
            image = nil
            return
        }

        if let cachedImage = imageCache.object(
            forKey: url as NSURL
        ) {
            image = cachedImage
            return
        }

        image = nil

        imageTask = session.dataTask(
            with: url
        ) { [weak self] data, response, error in
            guard let self else {
                return
            }

            guard error == nil,
                  isSuccessfulResponse(response),
                  let data,
                  let image = NSImage(data: data) else {
                return
            }

            DispatchQueue.main.async {
                guard self.loadID == currentLoadID else {
                    return
                }

                self.imageCache.setObject(
                    image,
                    forKey: url as NSURL,
                    cost: data.count
                )

                self.image = image
                self.imageTask = nil
            }
        }

        imageTask?.resume()
    }

    // MARK: - Search Helpers

    private func bestMatch(
        results: [Result],
        artist: String,
        title: String
    ) -> URL? {
        if let exactMatch = results.first(
            where: { result in
                normalize(result.artistName ?? "") == artist
                    && normalize(result.trackName ?? "") == title
            }
        ) {
            return exactMatch.artworkUrl100
        }

        return results
            .compactMap(\.artworkUrl100)
            .first
    }

    private func makeHighResolutionURL(
        _ url: URL
    ) -> URL {
        let string = url.absoluteString
            .replacingOccurrences(
                of: "100x100bb",
                with: "600x600bb"
            )

        return URL(
            string: string
        ) ?? url
    }

    private func cacheKey(
        artist: String,
        title: String
    ) -> String {
        "\(artist)|\(title)"
    }

    private func normalizedText(
        _ value: String
    ) -> String {
        normalize(value)
    }

    private func normalize(
        _ value: String
    ) -> String {
        value
            .lowercased()
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            .replacingOccurrences(
                of: "\\s+",
                with: " ",
                options: .regularExpression
            )
    }

    private func isSuccessfulResponse(
        _ response: URLResponse?
    ) -> Bool {
        guard let response = response as? HTTPURLResponse else {
            return false
        }

        return 200..<300 ~= response.statusCode
    }

    private func isCancellationError(
        _ error: Error
    ) -> Bool {
        guard let urlError = error as? URLError else {
            return false
        }

        return urlError.code == .cancelled
    }

    private func cancelImageTask() {
        imageTask?.cancel()
        imageTask = nil
    }
}
