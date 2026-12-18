//
//  RadioStation.swift
//  MacRadio
//

import Foundation

struct RadioStation: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var genre: String? = nil
    var streamURL: URL
    var artworkURL: URL? = nil
    var country: String? = nil
    var tags: [String] = []
    var description: String? = nil
    var websiteURL: URL? = nil
    var isFavorite: Bool = false

    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case genre
        case streamURL
        case artworkURL
        case country
        case tags
        case description
        case websiteURL
        case isFavorite
    }
}

extension RadioStation {

    init(
        from decoder: Decoder
    ) throws {
        let container = try decoder.container(
            keyedBy: CodingKeys.self
        )

        id = try container.decode(
            UUID.self,
            forKey: .id
        )

        name = try container.decode(
            String.self,
            forKey: .name
        )

        genre = try container.decodeIfPresent(
            String.self,
            forKey: .genre
        )

        streamURL = try container.decode(
            URL.self,
            forKey: .streamURL
        )

        artworkURL = try container.decodeIfPresent(
            URL.self,
            forKey: .artworkURL
        )

        country = try container.decodeIfPresent(
            String.self,
            forKey: .country
        )

        tags = try container.decodeIfPresent(
            [String].self,
            forKey: .tags
        ) ?? []

        description = try container.decodeIfPresent(
            String.self,
            forKey: .description
        )

        websiteURL = try container.decodeIfPresent(
            URL.self,
            forKey: .websiteURL
        )

        isFavorite = try container.decodeIfPresent(
            Bool.self,
            forKey: .isFavorite
        ) ?? false
    }
}
