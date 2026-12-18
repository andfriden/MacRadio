//
//  ICYMetadataReader.swift
//  MacRadio
//

import Foundation
import Combine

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

private final class ICYSessionDelegate: NSObject, URLSessionDataDelegate {

    weak var owner: ICYMetadataReader?

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping (
            URLSession.ResponseDisposition
        ) -> Void
    ) {
        guard let owner else {
            completionHandler(.cancel)
            return
        }

        owner.urlSession(
            session,
            dataTask: dataTask,
            didReceive: response,
            completionHandler: completionHandler
        )
    }

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive data: Data
    ) {
        owner?.urlSession(
            session,
            dataTask: dataTask,
            didReceive: data
        )
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didCompleteWithError error: Error?
    ) {
        owner?.urlSession(
            session,
            task: task,
            didCompleteWithError: error
        )
    }
}

final class ICYMetadataReader: NSObject, ObservableObject {

    private var session: URLSession?
    private var sessionDelegate: ICYSessionDelegate?
    private var task: URLSessionDataTask?

    private var metadataInterval = 0
    private var buffer = Data()

    // Identifies the currently active metadata session and prevents
    // callbacks from an older station/session from updating the UI.
    private var currentSessionID = UUID()

    private var probeCompletion: ((ICYStreamInfo?) -> Void)?
    private var probeTimeout: DispatchWorkItem?

    private let lock = NSRecursiveLock()
    private let probeTimeoutSeconds: TimeInterval = 10
    private let maxMetadataInterval = 1_048_576

    private var storedMetadataUpdateHandler:
        ((String) -> Void)?

    var onMetadataUpdate: ((String) -> Void)? {
        get {
            lock.lock()
            defer { lock.unlock() }
            return storedMetadataUpdateHandler
        }
        set {
            lock.lock()
            storedMetadataUpdateHandler = newValue
            lock.unlock()
        }
    }

    deinit {
        stop()
    }

    // MARK: - Start

    func start(
        url: URL
    ) {
        lock.lock()
        defer { lock.unlock() }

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

        let delegate = ICYSessionDelegate()
        delegate.owner = self

        let newSession = URLSession(
            configuration: configuration,
            delegate: delegate,
            delegateQueue: delegateQueue
        )

        let newTask = newSession.dataTask(
            with: request
        )

        sessionDelegate = delegate
        session = newSession
        task = newTask

        newTask.resume()
    }

    // MARK: - Probe

    func probe(
        url: URL,
        completion: @escaping (ICYStreamInfo?) -> Void
    ) {
        lock.lock()
        defer { lock.unlock() }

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

        let delegate = ICYSessionDelegate()
        delegate.owner = self

        let newSession = URLSession(
            configuration: configuration,
            delegate: delegate,
            delegateQueue: delegateQueue
        )

        let newTask = newSession.dataTask(
            with: request
        )

        sessionDelegate = delegate
        session = newSession
        task = newTask

        let probeSessionID = currentSessionID

        let timeout = DispatchWorkItem { [weak self] in
            guard let self else {
                return
            }

            self.lock.lock()

            guard self.currentSessionID == probeSessionID,
                  let completion = self.probeCompletion else {
                self.lock.unlock()
                return
            }

            self.probeCompletion = nil
            self.probeTimeout = nil

            self.task?.cancel()
            self.session?.invalidateAndCancel()
            self.sessionDelegate?.owner = nil

            self.task = nil
            self.session = nil
            self.sessionDelegate = nil

            self.metadataInterval = 0
            self.buffer.removeAll()

            self.lock.unlock()

            DispatchQueue.main.async {
                completion(nil)
            }
        }

        probeTimeout = timeout

        DispatchQueue.main.asyncAfter(
            deadline: .now() + probeTimeoutSeconds,
            execute: timeout
        )

        newTask.resume()
    }

    // MARK: - Stop

    func stop() {
        lock.lock()
        defer { lock.unlock() }

        probeTimeout?.cancel()
        probeTimeout = nil

        currentSessionID = UUID()

        task?.cancel()
        session?.invalidateAndCancel()
        sessionDelegate?.owner = nil

        task = nil
        session = nil
        sessionDelegate = nil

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
        lock.lock()

        guard ensureValid(
            session: session,
            dataTask: dataTask
        ) else {
            lock.unlock()
            completionHandler(.cancel)
            return
        }

        guard let response = response as? HTTPURLResponse else {
            if let completion = probeCompletion {
                probeCompletion = nil
                probeTimeout?.cancel()
                probeTimeout = nil

                task?.cancel()
                self.session?.invalidateAndCancel()
                sessionDelegate?.owner = nil

                task = nil
                self.session = nil
                sessionDelegate = nil

                lock.unlock()
                completionHandler(.cancel)

                DispatchQueue.main.async {
                    completion(nil)
                }

                return
            }

            lock.unlock()
            completionHandler(.allow)
            return
        }

        metadataInterval = icyMetadataInterval(
            from: response
        )

        if let completion = probeCompletion {
            probeCompletion = nil
            probeTimeout?.cancel()
            probeTimeout = nil

            let streamInfo = makeStreamInfo(
                from: response
            )

            task?.cancel()
            self.session?.invalidateAndCancel()
            sessionDelegate?.owner = nil

            task = nil
            self.session = nil
            sessionDelegate = nil

            metadataInterval = 0
            buffer.removeAll()

            lock.unlock()

            completionHandler(.cancel)

            DispatchQueue.main.async {
                completion(streamInfo)
            }

            return
        }

        lock.unlock()
        completionHandler(.allow)
    }

    // MARK: - URLSession Data

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive data: Data
    ) {
        lock.lock()
        defer { lock.unlock() }

        guard ensureValid(
            session: session,
            dataTask: dataTask
        ) else {
            return
        }

        guard !data.isEmpty,
              metadataInterval > 0 else {
            return
        }

        buffer.append(data)
        processBuffer()
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didCompleteWithError error: Error?
    ) {
        lock.lock()

        guard session === self.session,
              task === self.task else {
            lock.unlock()
            return
        }

        let completion = probeCompletion

        probeCompletion = nil
        probeTimeout?.cancel()
        probeTimeout = nil

        session.invalidateAndCancel()
        sessionDelegate?.owner = nil

        self.task = nil
        self.session = nil
        self.sessionDelegate = nil

        metadataInterval = 0
        buffer.removeAll()

        lock.unlock()

        if let completion {
            DispatchQueue.main.async {
                completion(nil)
            }
        }
    }

    // MARK: - Buffer Processing

    private func processBuffer() {
        let packets = Self.drainMetadataPackets(
            from: &buffer,
            metadataInterval: metadataInterval
        )

        for metadataData in packets {
            parse(metadataData)
        }
    }

    static func drainMetadataPackets(
        from buffer: inout Data,
        metadataInterval: Int
    ) -> [Data] {
        guard metadataInterval > 0 else {
            return []
        }

        var packets: [Data] = []

        while buffer.count >= metadataInterval + 1 {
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
                break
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

                packets.append(
                    Data(
                        buffer[metadataStart..<metadataEnd]
                    )
                )
            }

            buffer.removeFirst(totalLength)
        }

        return packets
    }

    // MARK: - Metadata Parsing

    func parse(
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

        guard let rawStreamTitle = extractRawStreamTitle(
            from: text
        ) else {
            return
        }

        let cleanedRawTitle = cleanMetadataValue(
            rawStreamTitle
        )

        if cleanedRawTitle.isEmpty {
            deliverMetadataUpdate("")
            return
        }

        guard let title = parseStreamTitle(
            from: cleanedRawTitle
        ) else {
            return
        }

        let cleanedTitle = cleanMetadataValue(
            title
        )

        guard !cleanedTitle.isEmpty else {
            return
        }

        deliverMetadataUpdate(
            cleanedTitle
        )
    }

    private func deliverMetadataUpdate(
        _ streamTitle: String
    ) {
        lock.lock()
        let callbackSessionID = currentSessionID
        lock.unlock()

        DispatchQueue.main.async { [weak self] in
            guard let self else {
                return
            }

            self.lock.lock()
            let isCurrentSession =
                self.currentSessionID == callbackSessionID
            self.lock.unlock()

            guard isCurrentSession else {
                return
            }

            self.onMetadataUpdate?(
                streamTitle
            )
        }
    }

    // MARK: - Stream Title

    private func extractRawStreamTitle(
        from text: String
    ) -> String? {
        let marker = "StreamTitle="

        guard let range = text.range(
            of: marker,
            options: .caseInsensitive
        ) else {
            return nil
        }

        var metadata = String(
            text[range.upperBound...]
        )
        .trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard let first = metadata.first else {
            return ""
        }

        if first == "'" || first == "\"" {
            let quote = first

            metadata.removeFirst()

            let closingSequence = "\(quote);"

            if let closingRange = metadata.range(
                of: closingSequence
            ) {
                return String(
                    metadata[..<closingRange.lowerBound]
                )
            }

            if let lastQuote = metadata.lastIndex(
                of: quote
            ),
            metadata.index(
                after: lastQuote
            ) == metadata.endIndex {
                return String(
                    metadata[..<lastQuote]
                )
            }

            if let firstQuote = metadata.firstIndex(
                of: quote
            ) {
                return String(
                    metadata[..<firstQuote]
                )
            }
        }

        if let semicolon = metadata.firstIndex(
            of: ";"
        ) {
            return String(
                metadata[..<semicolon]
            )
        }

        return metadata
    }

    private func parseStreamTitle(
        from metadata: String
    ) -> String? {
        // Format:
        // title="Sorry",artist="JUSTIN BIEBER",...
        if containsKeyValueTrack(metadata) {
            return extractKeyValueTrack(
                from: metadata
            )
        }

        // Format:
        // Artist - Title
        // or:
        // Artist - text="Title" song_spot="..." ...
        if metadata.contains(" - ") {
            return extractSeparatedTrack(
                from: metadata
            )
        }

        // Title-only stream: title="Title" ... or a plain title string.
        if let quotedTitle = extractQuotedValue(
            named: "title",
            from: metadata
        ) {
            let cleanedTitle = cleanMetadataValue(
                quotedTitle
            )

            return cleanedTitle.isEmpty
                ? nil
                : cleanedTitle
        }

        if metadata.range(
            of: "artist=",
            options: .caseInsensitive
        ) != nil {
            return nil
        }

        if metadata.range(
            of: #"(^[-–—]\s)|(\s[-–—]$)|(^[-–—]$)"#,
            options: .regularExpression
        ) != nil {
            return nil
        }

        guard !isServiceMetadata(
            metadata
        ) else {
            return nil
        }

        return metadata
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

        if let windows1251 = String(
            data: data,
            encoding: .windowsCP1251
        ),
        prefersWindows1251(windows1251) {
            return windows1251
        }

        if let windows1252 = String(
            data: data,
            encoding: .windowsCP1252
        ) {
            return windows1252
        }

        if let windows1251 = String(
            data: data,
            encoding: .windowsCP1251
        ) {
            return windows1251
        }

        if let isoLatin1 = String(
            data: data,
            encoding: .isoLatin1
        ) {
            return isoLatin1
        }

        return ""
    }

    private func prefersWindows1251(
        _ text: String
    ) -> Bool {
        var letterCount = 0
        var cyrillicCount = 0

        for scalar in text.unicodeScalars {
            guard CharacterSet.letters.contains(
                scalar
            ) else {
                continue
            }

            letterCount += 1

            if (0x0400...0x04FF).contains(
                scalar.value
            ) {
                cyrillicCount += 1
            }
        }

        guard cyrillicCount >= 2,
              letterCount > 0 else {
            return false
        }

        return Double(cyrillicCount)
            / Double(letterCount) >= 0.3
    }

    // MARK: - Headers

    func icyMetadataInterval(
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
            return validMetadataInterval(
                interval
            )
        }

        if let number = header.value as? NSNumber {
            return validMetadataInterval(
                number.intValue
            )
        }

        return 0
    }

    private func validMetadataInterval(
        _ interval: Int
    ) -> Int {
        guard interval > 0,
              interval <= maxMetadataInterval else {
            return 0
        }

        return interval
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
