//
//  ICYMetadataReader.swift
//  MacRadio
//

import Foundation

struct ICYStreamInfo {
    let name: String?
    let genre: String?
    let description: String?
    let websiteURL: URL?
    let contentType: String?
    let bitrate: Int?
    let sampleRate: Int?
    let channels: Int?
    let metadataInterval: Int
}

final class ICYMetadataReader: NSObject, URLSessionDataDelegate {

    private var session: URLSession?
    private var task: URLSessionDataTask?

    private var metadataInterval = 0
    private var buffer = Data()

    // Identifies the currently active metadata session and prevents
    // callbacks from an older station/session from updating the UI.
    private var currentSessionID = UUID()

    private var probeCompletion: ((ICYStreamInfo?) -> Void)?

    var onMetadataUpdate: ((String) -> Void)?

    // MARK: - Start

    func start(
        url: URL
    ) {
        stop()

        currentSessionID = UUID()
        metadataInterval = 0
        buffer.removeAll()

        var request = URLRequest(
            url: url
        )

        request.setValue(
            "1",
            forHTTPHeaderField: "Icy-MetaData"
        )

        let configuration = URLSessionConfiguration.default

        let delegateQueue = OperationQueue()
        delegateQueue.maxConcurrentOperationCount = 1

        let newSession = URLSession(
            configuration: configuration,
            delegate: self,
            delegateQueue: delegateQueue
        )

        let newTask = newSession.dataTask(
            with: request
        )

        session = newSession
        task = newTask

        newTask.resume()
    }

    // MARK: - Probe

    func probe(
        url: URL,
        completion: @escaping (ICYStreamInfo?) -> Void
    ) {
        stop()

        probeCompletion = completion
        currentSessionID = UUID()
        metadataInterval = 0
        buffer.removeAll()

        var request = URLRequest(
            url: url
        )

        request.setValue(
            "1",
            forHTTPHeaderField: "Icy-MetaData"
        )

        let configuration = URLSessionConfiguration.default

        let delegateQueue = OperationQueue()
        delegateQueue.maxConcurrentOperationCount = 1

        let newSession = URLSession(
            configuration: configuration,
            delegate: self,
            delegateQueue: delegateQueue
        )

        let newTask = newSession.dataTask(
            with: request
        )

        session = newSession
        task = newTask

        newTask.resume()
    }

    // MARK: - Stop

    func stop() {
        currentSessionID = UUID()

        task?.cancel()
        session?.invalidateAndCancel()

        task = nil
        session = nil

        probeCompletion = nil

        metadataInterval = 0
        buffer.removeAll()
    }

    // MARK: - URLSession Response

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping (
            URLSession.ResponseDisposition
        ) -> Void
    ) {
        guard ensureValid(
            session: session,
            dataTask: dataTask
        ) else {
            completionHandler(.cancel)
            return
        }

        guard let response = response as? HTTPURLResponse else {
            completionHandler(.allow)
            return
        }

        metadataInterval = icyMetadataInterval(
            from: response
        )

        if let completion = probeCompletion {
            probeCompletion = nil

            let streamInfo = makeStreamInfo(
                from: response
            )

            completionHandler(.cancel)

            self.task?.cancel()
            self.session?.invalidateAndCancel()

            self.task = nil
            self.session = nil

            DispatchQueue.main.async {
                completion(streamInfo)
            }

            return
        }

        completionHandler(.allow)
    }

    // MARK: - URLSession Data

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive data: Data
    ) {
        guard ensureValid(
            session: session,
            dataTask: dataTask
        ) else {
            return
        }

        guard !data.isEmpty else {
            return
        }

        buffer.append(data)
        processBuffer()
    }

    // MARK: - Buffer Processing

    private func processBuffer() {
        guard metadataInterval > 0 else {
            return
        }

        while true {
            guard buffer.count >= metadataInterval + 1 else {
                return
            }

            let metadataLengthByte = buffer[
                buffer.startIndex.advanced(
                    by: metadataInterval
                )
            ]

            let metadataLength =
                Int(metadataLengthByte) * 16

            let totalLength =
                metadataInterval
                + 1
                + metadataLength

            guard buffer.count >= totalLength else {
                return
            }

            if metadataLength > 0 {
                let metadataStart = buffer.startIndex
                    .advanced(
                        by: metadataInterval + 1
                    )

                let metadataEnd = metadataStart
                    .advanced(
                        by: metadataLength
                    )

                let metadataData = Data(
                    buffer[metadataStart..<metadataEnd]
                )

                parse(metadataData)
            }

            buffer.removeFirst(totalLength)
        }
    }

    // MARK: - Metadata Parsing

    private func parse(
        _ data: Data
    ) {
        let text = decodeMetadata(data)
            .trimmingCharacters(
                in:
                    .whitespacesAndNewlines
                    .union(.controlCharacters)
            )

        guard !text.isEmpty else {
            return
        }

        guard let title = extractStreamTitle(
            from: text
        ) else {
            return
        }

        let cleanedTitle = title
            .replacingOccurrences(
                of: "\0",
                with: ""
            )
            .trimmingCharacters(
                in:
                    .whitespacesAndNewlines
                    .union(.controlCharacters)
            )

        guard !cleanedTitle.isEmpty else {
            return
        }

        let callbackSessionID = currentSessionID

        DispatchQueue.main.async { [weak self] in
            guard let self,
                  self.currentSessionID == callbackSessionID else {
                return
            }

            self.onMetadataUpdate?(
                cleanedTitle
            )
        }
    }

    // MARK: - Stream Title

    private func extractStreamTitle(
        from text: String
    ) -> String? {
        let marker = "StreamTitle="

        guard let range = text.range(
            of: marker,
            options: .caseInsensitive
        ) else {
            return nil
        }

        let metadata = String(
            text[range.upperBound...]
        )
        .trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !metadata.isEmpty else {
            return nil
        }

        // Format:
        // StreamTitle='title="Sorry",artist="JUSTIN BIEBER",...';
        if containsKeyValueTrack(metadata) {
            return extractKeyValueTrack(
                from: metadata
            )
        }

        // Format:
        // StreamTitle='Artist - Title';
        // or:
        // StreamTitle='Artist - text="Title" song_spot="..." ...';
        if metadata.contains(" - ") {
            return extractSeparatedTrack(
                from: metadata
            )
        }

        return nil
    }

    // MARK: - Key/Value Track

    private func containsKeyValueTrack(
        _ metadata: String
    ) -> Bool {
        metadata.range(
            of: "title=",
            options: .caseInsensitive
        ) != nil
        &&
        metadata.range(
            of: "artist=",
            options: .caseInsensitive
        ) != nil
    }

    private func extractKeyValueTrack(
        from metadata: String
    ) -> String? {
        guard let title = extractQuotedValue(
            named: "title",
            from: metadata
        ),
        let artist = extractQuotedValue(
            named: "artist",
            from: metadata
        ) else {
            return nil
        }

        let cleanedArtist = cleanMetadataValue(
            artist
        )

        let cleanedTitle = cleanMetadataValue(
            title
        )

        guard !cleanedArtist.isEmpty,
              !cleanedTitle.isEmpty else {
            return nil
        }

        return "\(cleanedArtist) - \(cleanedTitle)"
    }

    // MARK: - Separated Track

    private func extractSeparatedTrack(
        from metadata: String
    ) -> String? {
        let value: String

        if let quote = metadata.first,
           quote == "'" || quote == "\"" {
            let start = metadata.index(
                after: metadata.startIndex
            )

            guard let end = metadata[start...]
                .firstIndex(
                    of: quote
                ) else {
                return nil
            }

            value = String(
                metadata[start..<end]
            )
        } else if let semicolon = metadata.firstIndex(
            of: ";"
        ) {
            value = String(
                metadata[..<semicolon]
            )
        } else {
            value = metadata
        }

        let cleanedValue = cleanMetadataValue(
            value
        )

        guard let separatorRange = cleanedValue.range(
            of: " - "
        ) else {
            return nil
        }

        let artist = String(
            cleanedValue[..<separatorRange.lowerBound]
        )
        .trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let titlePart = String(
            cleanedValue[separatorRange.upperBound...]
        )
        .trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !artist.isEmpty,
              !titlePart.isEmpty else {
            return nil
        }

        // Some stations send:
        // Artist - text="Title" song_spot="..." ...
        if let textTitle = extractQuotedValue(
            named: "text",
            from: titlePart
        ) {
            let cleanedTitle = cleanMetadataValue(
                textTitle
            )

            guard !cleanedTitle.isEmpty else {
                return nil
            }

            return "\(artist) - \(cleanedTitle)"
        }

        guard !isServiceMetadata(
            titlePart
        ) else {
            return nil
        }

        return "\(artist) - \(titlePart)"
    }

    // MARK: - Quoted Values

    private func extractQuotedValue(
        named name: String,
        from text: String
    ) -> String? {
        let marker = "\(name)="

        guard let markerRange = text.range(
            of: marker,
            options: .caseInsensitive
        ) else {
            return nil
        }

        var start = markerRange.upperBound

        while start < text.endIndex,
              text[start].isWhitespace {
            start = text.index(
                after: start
            )
        }

        guard start < text.endIndex else {
            return nil
        }

        guard text[start] == "\""
                || text[start] == "'" else {
            return nil
        }

        let quote = text[start]

        start = text.index(
            after: start
        )

        guard let end = text[start...]
            .firstIndex(
                of: quote
            ) else {
            return nil
        }

        return String(
            text[start..<end]
        )
    }

    // MARK: - Service Metadata

    private func isServiceMetadata(
        _ value: String
    ) -> Bool {
        let normalized = value
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            .lowercased()

        return normalized.hasPrefix("text=")
            || normalized.hasPrefix("url=")
            || normalized.hasPrefix("song_spot=")
            || normalized.hasPrefix("mediabaseid=")
            || normalized.hasPrefix("itunestrackid=")
            || normalized.hasPrefix("amgtrackid=")
            || normalized.hasPrefix("amgartistid=")
            || normalized.hasPrefix("taid=")
            || normalized.hasPrefix("tpid=")
            || normalized.hasPrefix("cartcutid=")
    }

    private func cleanMetadataValue(
        _ value: String
    ) -> String {
        value
            .replacingOccurrences(
                of: "\0",
                with: ""
            )
            .trimmingCharacters(
                in:
                    .whitespacesAndNewlines
                    .union(.controlCharacters)
            )
    }

    // MARK: - Decoding

    private func decodeMetadata(
        _ data: Data
    ) -> String {
        if let utf8 = String(
            data: data,
            encoding: .utf8
        ) {
            return utf8
        }

        if let windows1252 = String(
            data: data,
            encoding: .windowsCP1252
        ) {
            return windows1252
        }

        if let isoLatin1 = String(
            data: data,
            encoding: .isoLatin1
        ) {
            return isoLatin1
        }

        return ""
    }

    // MARK: - Headers

    private func icyMetadataInterval(
        from response: HTTPURLResponse
    ) -> Int {
        guard let header = response.allHeaderFields.first(
            where: { key, _ in
                String(
                    describing: key
                )
                .caseInsensitiveCompare(
                    "icy-metaint"
                ) == .orderedSame
            }
        ) else {
            return 0
        }

        if let stringValue = header.value as? String,
           let interval = Int(
               stringValue.trimmingCharacters(
                   in: .whitespacesAndNewlines
               )
           ) {
            return max(
                0,
                interval
            )
        }

        if let number = header.value as? NSNumber {
            return max(
                0,
                number.intValue
            )
        }

        return 0
    }

    private func makeStreamInfo(
        from response: HTTPURLResponse
    ) -> ICYStreamInfo {
        let audioInfo = headerValue(
            "icy-audio-info",
            from: response
        )

        return ICYStreamInfo(
            name: headerValue(
                "icy-name",
                from: response
            ),
            genre: headerValue(
                "icy-genre",
                from: response
            ),
            description: headerValue(
                "icy-description",
                from: response
            ),
            websiteURL: URL(
                string:
                    headerValue(
                        "icy-url",
                        from: response
                    ) ?? ""
            ),
            contentType: headerValue(
                "content-type",
                from: response
            ),
            bitrate: audioInfoValue(
                "bitrate",
                from: audioInfo
            ),
            sampleRate: audioInfoValue(
                "samplerate",
                from: audioInfo
            ),
            channels: audioInfoValue(
                "channels",
                from: audioInfo
            ),
            metadataInterval: metadataInterval
        )
    }

    private func headerValue(
        _ name: String,
        from response: HTTPURLResponse
    ) -> String? {
        for (key, value) in response.allHeaderFields {
            guard String(
                describing: key
            )
            .caseInsensitiveCompare(
                name
            ) == .orderedSame else {
                continue
            }

            let stringValue = String(
                describing: value
            )
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

            return stringValue.isEmpty
                ? nil
                : stringValue
        }

        return nil
    }

    private func audioInfoValue(
        _ name: String,
        from value: String?
    ) -> Int? {
        guard let value else {
            return nil
        }

        for component in value.split(
            separator: ";"
        ) {
            let parts = component.split(
                separator: "=",
                maxSplits: 1
            )

            guard parts.count == 2,
                  parts[0]
                    .trimmingCharacters(
                        in: .whitespaces
                    )
                    .caseInsensitiveCompare(
                        name
                    ) == .orderedSame,
                  let number = Int(
                      parts[1]
                        .trimmingCharacters(
                            in: .whitespaces
                        )
                    ) else {
                continue
            }

            return number
        }

        return nil
    }

    // MARK: - Validation

    private func ensureValid(
        session: URLSession,
        dataTask: URLSessionDataTask
    ) -> Bool {
        session === self.session &&
        dataTask === self.task
    }
}
