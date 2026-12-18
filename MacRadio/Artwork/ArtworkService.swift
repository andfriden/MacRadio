//
//  ArtworkService.swift
//  MacRadio
//

import Foundation
import AppKit
import Combine

@MainActor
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

    private enum ArtworkCacheEntry {
        case found(URL)
        case notFound
    }

    private struct LRUCache<Key: Hashable, Value> {
        private var storage: [Key: Value] = [:]
        private var order: [Key] = []
        private let limit: Int

        init(limit: Int) {
            self.limit = limit
        }

        mutating func value(forKey key: Key) -> Value? {
            guard let value = storage[key] else {
                return nil
            }

            touch(key)
            return value
        }

        mutating func insert(
            _ value: Value,
            forKey key: Key
        ) {
            storage[key] = value
            touch(key)

            while order.count > limit {
                let oldestKey = order.removeFirst()
                storage.removeValue(forKey: oldestKey)
            }
        }

        private mutating func touch(_ key: Key) {
            if let index = order.firstIndex(of: key) {
                order.remove(at: index)
            }

            order.append(key)
        }
    }

    private let session: URLSession
    private let imageCache = NSCache<NSURL, NSImage>()

    private var artworkCache = LRUCache<String, ArtworkCacheEntry>(
        limit: 200
    )

    private var imageTask: URLSessionDataTask?
    private var loadID = UUID()

    init(
        session: URLSession = .shared
    ) {
        self.session = session

        imageCache.countLimit = 50
        imageCache.totalCostLimit = 50 * 1024 * 1024
    }

    deinit {
        imageTask?.cancel()
    }

    // MARK: - Artwork Search

    func artwork(
        for track: Track
    ) async -> URL? {
        let artist = canonicalText(track.artist)
        let title = canonicalText(track.title)

        guard !title.isEmpty else {
            return nil
        }

        let key = cacheKey(
            artist: artist,
            title: title
        )

        if let cachedEntry = cachedArtwork(
            forKey: key
        ) {
            switch cachedEntry {
            case .found(let url):
                return url

            case .notFound:
                return nil
            }
        }

        guard !Task.isCancelled else {
            return nil
        }

        do {
            for country in searchStorefronts() {
                guard !Task.isCancelled else {
                    return nil
                }

                let results = try await search(
                    artist: artist,
                    title: title,
                    country: country
                )

                guard !Task.isCancelled else {
                    return nil
                }

                guard let artworkURL = bestMatch(
                    results: results,
                    artist: artist,
                    title: title
                ) else {
                    continue
                }

                let highResolutionURL =
                    makeHighResolutionURL(
                        artworkURL
                    )

                storeArtworkCache(
                    .found(highResolutionURL),
                    forKey: key
                )

                return highResolutionURL
            }
        } catch {
            return nil
        }

        storeArtworkCache(
            .notFound,
            forKey: key
        )

        return nil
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

        let task = session.dataTask(
            with: url
        ) { [weak self] data, response, error in
            Task { @MainActor [weak self] in
                guard let self,
                      self.loadID == currentLoadID else {
                    return
                }

                self.imageTask = nil

                guard error == nil,
                      Self.isSuccessfulResponse(response),
                      let data,
                      let image = NSImage(data: data) else {
                    return
                }

                self.imageCache.setObject(
                    image,
                    forKey: url as NSURL,
                    cost: data.count
                )

                self.image = image
            }
        }

        imageTask = task
        task.resume()
    }

    // MARK: - Search Request

    private func search(
        artist: String,
        title: String,
        country: String
    ) async throws -> [Result] {
        let term = artist.isEmpty
            ? title
            : "\(artist) \(title)"

        guard var components = URLComponents(
            string: "https://itunes.apple.com/search"
        ) else {
            return []
        }

        components.queryItems = [
            URLQueryItem(
                name: "term",
                value: term
            ),
            URLQueryItem(
                name: "country",
                value: country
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
                value: "10"
            )
        ]

        guard let url = components.url else {
            return []
        }

        let (data, response) = try await session.data(
            from: url
        )

        guard Self.isSuccessfulResponse(response) else {
            throw URLError(.badServerResponse)
        }

        let searchResponse = try JSONDecoder().decode(
            SearchResponse.self,
            from: data
        )

        return searchResponse.results
    }

    private func searchStorefronts() -> [String] {
        var countries: [String] = []

        if let region = Locale.current.region?
            .identifier
            .uppercased(),
           region.count == 2 {
            countries.append(region)
        }

        for fallback in ["RU", "US"]
            where !countries.contains(fallback) {
            countries.append(fallback)
        }

        return countries
    }

    // MARK: - Match Helpers

    private func bestMatch(
        results: [Result],
        artist: String,
        title: String
    ) -> URL? {
        results.first { result in
            guard let trackName = result.trackName else {
                return false
            }

            guard canonicalText(trackName) == title else {
                return false
            }

            if artist.isEmpty {
                return true
            }

            guard let artistName = result.artistName else {
                return false
            }

            return canonicalText(artistName) == artist
        }?
        .artworkUrl100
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

    // MARK: - Cache

    private func cacheKey(
        artist: String,
        title: String
    ) -> String {
        "\(artist)|\(title)"
    }

    private func cachedArtwork(
        forKey key: String
    ) -> ArtworkCacheEntry? {
        artworkCache.value(forKey: key)
    }

    private func storeArtworkCache(
        _ entry: ArtworkCacheEntry,
        forKey key: String
    ) {
        artworkCache.insert(
            entry,
            forKey: key
        )
    }

    // MARK: - Normalization

    private func canonicalText(
        _ value: String
    ) -> String {
        var text = value

        text = text.replacingOccurrences(
            of: #"\s*[\(\[\{][^\)\]\}]*[\)\]\}]"#,
            with: "",
            options: .regularExpression
        )

        text = text.replacingOccurrences(
            of: #"\s+(feat\.?|ft\.?|featuring)\s+.*$"#,
            with: "",
            options: [
                .regularExpression,
                .caseInsensitive
            ]
        )

        text = text.replacingOccurrences(
            of: #"\s+-\s+(remaster(ed)?|radio edit|single version|album version|live|mono|stereo|instrumental|acoustic).*$"#,
            with: "",
            options: [
                .regularExpression,
                .caseInsensitive
            ]
        )

        return text
            .folding(
                options: [
                    .caseInsensitive,
                    .diacriticInsensitive
                ],
                locale: .current
            )
            .replacingOccurrences(
                of: "[^\\p{L}\\p{N}]+",
                with: " ",
                options: .regularExpression
            )
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )
    }

    // MARK: - Response Helpers

    private nonisolated static func isSuccessfulResponse(
        _ response: URLResponse?
    ) -> Bool {
        guard let response = response as? HTTPURLResponse else {
            return false
        }

        return 200..<300 ~= response.statusCode
    }

    private func cancelImageTask() {
        imageTask?.cancel()
        imageTask = nil
    }
}
