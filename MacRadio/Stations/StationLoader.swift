import Foundation

enum StationLoaderError: LocalizedError {
    case missingResource
    case unreadable(Error)
    case invalidFormat(Error)

    var errorDescription: String? {
        switch self {
        case .missingResource:
            return "The bundled station list is missing."

        case .unreadable:
            return "The bundled station list could not be read."

        case .invalidFormat:
            return "The bundled station list has an invalid format."
        }
    }
}

struct StationLoadResult {
    let stations: [RadioStation]
    let skippedCount: Int
    let error: StationLoaderError?
}

enum StationValidator {

    static func isPlayable(
        _ url: URL
    ) -> Bool {
        guard let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host,
              !host.isEmpty else {
            return false
        }

        return true
    }

    static func sanitized(
        _ stations: [RadioStation]
    ) -> (
        stations: [RadioStation],
        skippedCount: Int
    ) {
        var result: [RadioStation] = []
        var seenIDs = Set<UUID>()
        var seenURLs = Set<String>()

        for station in stations {
            let trimmedName = station.name
                .trimmingCharacters(
                    in: .whitespacesAndNewlines
                )

            guard !trimmedName.isEmpty,
                  isPlayable(station.streamURL),
                  seenIDs.insert(station.id).inserted,
                  seenURLs.insert(
                      station.streamURL.absoluteString
                  ).inserted else {
                continue
            }

            result.append(station)
        }

        return (
            stations: result,
            skippedCount: stations.count - result.count
        )
    }
}

struct LossyStation: Decodable {

    let station: RadioStation?

    init(
        from decoder: Decoder
    ) throws {
        let container = try decoder.singleValueContainer()

        station = try? container.decode(
            RadioStation.self
        )
    }
}

enum StationDecoder {

    static func decode(
        from data: Data
    ) throws -> (
        stations: [RadioStation],
        skippedCount: Int
    ) {
        let entries = try JSONDecoder().decode(
            [LossyStation].self,
            from: data
        )

        let decodedStations = entries.compactMap(
            \.station
        )
        let invalidEntries =
            entries.count - decodedStations.count

        let sanitized = StationValidator.sanitized(
            decodedStations
        )

        return (
            stations: sanitized.stations,
            skippedCount:
                invalidEntries + sanitized.skippedCount
        )
    }
}

final class StationLoader {

    private let bundle: Bundle
    private let resourceName: String

    init(
        bundle: Bundle = .main,
        resourceName: String = "stations"
    ) {
        self.bundle = bundle
        self.resourceName = resourceName
    }

    func load() -> StationLoadResult {
        guard let url = bundle.url(
            forResource: resourceName,
            withExtension: "json"
        ) else {
            return StationLoadResult(
                stations: [],
                skippedCount: 0,
                error: .missingResource
            )
        }

        return load(
            from: url
        )
    }

    func load(
        from url: URL
    ) -> StationLoadResult {
        let data: Data

        do {
            data = try Data(
                contentsOf: url,
                options: .mappedIfSafe
            )
        } catch {
            return StationLoadResult(
                stations: [],
                skippedCount: 0,
                error: .unreadable(error)
            )
        }

        do {
            let decoded = try StationDecoder.decode(
                from: data
            )

            return StationLoadResult(
                stations: decoded.stations,
                skippedCount: decoded.skippedCount,
                error: nil
            )
        } catch {
            return StationLoadResult(
                stations: [],
                skippedCount: 0,
                error: .invalidFormat(error)
            )
        }
    }
}
