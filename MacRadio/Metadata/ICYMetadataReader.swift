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

    // Changes whenever a new stream session starts or the current one stops.
    // This prevents callbacks from an old URLSession from reaching the current stream.
    private var sessionID = UUID()

    private var probeCompletion: ((ICYStreamInfo?) -> Void)?

    var onMetadataUpdate: ((String) -> Void)?

    // MARK: - Start

    func start(
        url: URL
    ) {
        stop()

        sessionID = UUID()
        resetBufferState()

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
        sessionID = UUID()
        resetBufferState()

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
        sessionID = UUID()

        task?.cancel()
        session?.invalidateAndCancel()

        task = nil
        session = nil

        probeCompletion = nil

        resetBufferState()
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
        guard session === self.session,
              dataTask === self.task else {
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

        if probeCompletion != nil {
            let streamInfo = makeStreamInfo(
                from: response
            )

            let completion = probeCompletion

            probeCompletion = nil

            completionHandler(.cancel)

            self.task?.cancel()
            self.session?.invalidateAndCancel()

            self.task = nil
            self.session = nil

            DispatchQueue.main.async {
                completion?(streamInfo)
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
        guard session === self.session,
              dataTask === self.task,
              !data.isEmpty else {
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
                in: .whitespacesAndNewlines
                    .union(.controlCharacters)
            )
        print("ICY RAW METADATA:", text)
        guard !text.isEmpty,
              let title = extractStreamTitle(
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
                in: .whitespacesAndNewlines
            )

        guard !cleanedTitle.isEmpty else {
            return
        }

        let callbackSessionID = sessionID

        DispatchQueue.main.async { [weak self] in
            guard let self,
                  self.sessionID == callbackSessionID else {
                return
            }

            self.onMetadataUpdate?(
                cleanedTitle
            )
        }
    }

    private func extractStreamTitle(
        from text: String
    ) -> String? {
        let marker = "StreamTitle="

        guard let markerRange = text.range(
            of: marker,
            options: .caseInsensitive
        ) else {
            return nil
        }

        var valueStart = markerRange.upperBound

        while valueStart < text.endIndex {
            let character = text[valueStart]

            if character == "'" || character == "\"" {
                valueStart = text.index(
                    after: valueStart
                )
                break
            }

            if character.isWhitespace {
                valueStart = text.index(
                    after: valueStart
                )
                continue
            }

            break
        }

        var endIndex = valueStart

        while endIndex < text.endIndex {
            let character = text[endIndex]

            if character == "'" || character == "\"" {
                break
            }

            endIndex = text.index(
                after: endIndex
            )
        }

        guard endIndex > valueStart else {
            return nil
        }

        return String(
            text[valueStart..<endIndex]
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
        guard let value = headerValue(
            "icy-metaint",
            from: response
        ) else {
            return 0
        }

        return max(
            0,
            Int(value) ?? 0
        )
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
            .caseInsensitiveCompare(name) == .orderedSame else {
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
                    .caseInsensitiveCompare(name)
                    == .orderedSame,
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

    // MARK: - State

    private func resetBufferState() {
        metadataInterval = 0

        buffer.removeAll(
            keepingCapacity: true
        )
    }
}
