//
//  StreamTitleParser.swift
//  MacRadio
//

import Foundation

enum StreamTitleParser {

    private static let spacedSeparatorPattern = #"\s[-–—]\s"#
    private static let bareDashPattern = #"[-–—]"#

    static func splitArtistTitle(
        from streamTitle: String
    ) -> (artist: String, title: String)? {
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
}
