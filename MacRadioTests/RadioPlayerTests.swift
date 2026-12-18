import XCTest
import AVFoundation
import UserNotifications
@testable import MacRadio

@MainActor
final class RadioPlayerTests: XCTestCase {

    private func makePlayer() -> (
        player: RadioPlayer,
        settings: AppSettings
    ) {
        let context = TestDefaults.make()
        let settings = AppSettings(
            defaults: context.defaults
        )

        addTeardownBlock {
            TestDefaults.clean(
                context.defaults,
                suiteName: context.suiteName
            )
        }

        let player = RadioPlayer(
            settings: settings,
            artworkService: ArtworkService()
        )

        return (player, settings)
    }

    func testReconnectDelayUsesExponentialBackoff() {
        let context = makePlayer()

        XCTAssertEqual(
            context.player.reconnectDelayNanoseconds(
                forAttempt: 1
            ),
            2_000_000_000
        )
        XCTAssertEqual(
            context.player.reconnectDelayNanoseconds(
                forAttempt: 2
            ),
            4_000_000_000
        )
        XCTAssertEqual(
            context.player.reconnectDelayNanoseconds(
                forAttempt: 3
            ),
            8_000_000_000
        )
        XCTAssertEqual(
            context.player.reconnectDelayNanoseconds(
                forAttempt: 4
            ),
            16_000_000_000
        )
        XCTAssertEqual(
            context.player.reconnectDelayNanoseconds(
                forAttempt: 10
            ),
            16_000_000_000
        )
    }

    func testResumeWithoutStationStops() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.state = .paused
        context.player.resume()

        XCTAssertEqual(
            context.player.state,
            .stopped
        )
    }

    func testResumeWithPlayerSetsPlaying() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation = makeTestStation()
        context.player.player = AVPlayer()
        context.player.state = .paused

        context.player.resume()

        XCTAssertEqual(
            context.player.state,
            .playing
        )
    }

    func testResumeWithoutPlayerStartsNewStream() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation = makeTestStation()
        context.player.state = .paused

        context.player.resume()

        XCTAssertEqual(
            context.player.state,
            .connecting
        )
        XCTAssertNotNil(context.player.player)
    }

    func testPauseCancelsAllActiveStates() {
        let context = makePlayer()
        defer { context.player.stop() }

        let activeStates: [PlayerState] = [
            .playing,
            .connecting,
            .buffering,
            .reconnecting
        ]

        for activeState in activeStates {
            context.player.currentStation =
                makeTestStation()
            context.player.player = AVPlayer()
            context.player.state = activeState

            context.player.pause()

            XCTAssertEqual(
                context.player.state,
                .paused,
                "Expected pause from \(activeState)"
            )
        }
    }

    func testClearErrorWithoutStationStops() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation = nil
        context.player.state = .failed

        context.player.clearError()

        XCTAssertEqual(
            context.player.state,
            .stopped
        )
    }

    func testClearErrorRestartsCurrentStation() {
        let context = makePlayer()
        defer { context.player.stop() }

        let station = makeTestStation()
        context.player.currentStation = station
        context.player.state = .failed

        context.player.clearError()

        XCTAssertEqual(
            context.player.state,
            .connecting
        )
        XCTAssertEqual(
            context.player.currentStation?.id,
            station.id
        )
        XCTAssertNotNil(context.player.player)
    }

    func testResumeAfterSystemPauseRestartsStream() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation = makeTestStation()
        context.player.player = AVPlayer()
        context.player.state = .paused

        context.player.resumeAfterSystemPause()

        XCTAssertEqual(
            context.player.state,
            .connecting
        )
        XCTAssertNotNil(context.player.player)
    }

    func testStopClearsStationAndPlayer() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation = makeTestStation()
        context.player.player = AVPlayer()
        context.player.state = .playing

        context.player.stop()

        XCTAssertEqual(
            context.player.state,
            .stopped
        )
        XCTAssertNil(context.player.currentStation)
        XCTAssertNil(context.player.player)
    }

    func testVolumeClampedAndMute() {
        let context = makePlayer()
        defer { context.player.stop() }

        let avPlayer = AVPlayer()
        context.player.player = avPlayer

        context.settings.volume = 2.0
        XCTAssertEqual(context.settings.volume, 1.0)

        context.settings.volume = -1.0
        XCTAssertEqual(context.settings.volume, 0.0)

        context.settings.isMuted = false
        context.settings.volume = 0.5
        context.player.applyVolume()
        XCTAssertEqual(
            avPlayer.volume,
            0.5,
            accuracy: 0.001
        )

        context.settings.isMuted = true
        context.player.applyVolume()
        XCTAssertEqual(
            avPlayer.volume,
            0,
            accuracy: 0.001
        )

        context.settings.isMuted = false
        context.player.setVolume(1.5)
        XCTAssertEqual(context.settings.volume, 1.0)
        XCTAssertEqual(
            avPlayer.volume,
            1.0,
            accuracy: 0.001
        )

        context.player.setVolume(-1.0)
        XCTAssertEqual(context.settings.volume, 0.0)
        XCTAssertEqual(
            avPlayer.volume,
            0.0,
            accuracy: 0.001
        )
    }

    func testSettingsClampStoredVolume() {
        let context = TestDefaults.make()
        defer {
            TestDefaults.clean(
                context.defaults,
                suiteName: context.suiteName
            )
        }

        context.defaults.set(
            -3.0,
            forKey: "volume"
        )

        let lowSettings = AppSettings(
            defaults: context.defaults
        )
        XCTAssertEqual(lowSettings.volume, 0.0)

        context.defaults.set(
            4.0,
            forKey: "volume"
        )

        let highSettings = AppSettings(
            defaults: context.defaults
        )
        XCTAssertEqual(highSettings.volume, 1.0)
    }

    func testPlaybackFailureSchedulesReconnect() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation = makeTestStation()
        context.player.player = AVPlayer()
        context.player.state = .playing

        context.player.handlePlaybackFailure()

        XCTAssertEqual(
            context.player.state,
            .reconnecting
        )
        XCTAssertEqual(
            context.player.reconnectAttempts,
            1
        )
        XCTAssertNotNil(context.player.reconnectTask)
    }

    func testFinalPlaybackFailureTearsDownStream() {
        let context = makePlayer()
        defer { context.player.stop() }

        let station = makeTestStation()
        context.player.currentStation = station
        context.player.player = AVPlayer()
        context.player.state = .playing
        context.player.reconnectAttempts =
            context.player.maxReconnectAttempts

        context.player.handlePlaybackFailure()

        XCTAssertEqual(
            context.player.state,
            .failed
        )
        XCTAssertNil(context.player.player)
        XCTAssertEqual(
            context.player.currentStation?.id,
            station.id
        )
    }

    func testReconnectTransitionsToConnecting() {
        let context = makePlayer()
        defer { context.player.stop() }

        let station = makeTestStation()
        context.player.currentStation = station
        context.player.player = AVPlayer()
        context.player.state = .reconnecting

        context.player.reconnect(
            station: station
        )

        XCTAssertEqual(
            context.player.state,
            .connecting
        )
        XCTAssertNotNil(context.player.player)
    }

    func testSystemPauseCoversActiveStatesAndResumes() {
        let activeStates: [PlayerState] = [
            .playing,
            .connecting,
            .buffering,
            .reconnecting
        ]

        for activeState in activeStates {
            let context = makePlayer()

            context.player.currentStation =
                makeTestStation()
            context.player.player = AVPlayer()
            context.player.state = activeState

            context.player.pauseForSystem()

            XCTAssertEqual(
                context.player.state,
                .paused,
                "Expected paused from \(activeState)"
            )
            XCTAssertTrue(
                context.player
                    .shouldResumeAfterSystemPause
            )

            context.player
                .resumeAfterSystemPauseIfNeeded()

            XCTAssertEqual(
                context.player.state,
                .connecting
            )
            XCTAssertFalse(
                context.player
                    .shouldResumeAfterSystemPause
            )
            XCTAssertNotNil(context.player.player)

            context.player.stop()
        }
    }

    func testSystemPauseIgnoresInactiveStates() {
        let inactiveStates: [PlayerState] = [
            .paused,
            .stopped,
            .failed
        ]

        for inactiveState in inactiveStates {
            let context = makePlayer()

            context.player.currentStation =
                makeTestStation()
            context.player.player = AVPlayer()
            context.player.state = inactiveState

            context.player.pauseForSystem()

            XCTAssertEqual(
                context.player.state,
                inactiveState
            )
            XCTAssertFalse(
                context.player
                    .shouldResumeAfterSystemPause
            )

            context.player.stop()
        }
    }

    func testManualResumeClearsPendingSystemResume() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation =
            makeTestStation()
        context.player.player = AVPlayer()
        context.player.state = .playing

        context.player.pauseForSystem()

        XCTAssertTrue(
            context.player.shouldResumeAfterSystemPause
        )

        context.player.resume()

        XCTAssertEqual(
            context.player.state,
            .playing
        )
        XCTAssertFalse(
            context.player.shouldResumeAfterSystemPause
        )

        context.player.resumeAfterSystemPauseIfNeeded()

        XCTAssertEqual(
            context.player.state,
            .playing
        )
    }

    func testPlayerDeallocatesWhileReconnectScheduled() {
        weak var weakPlayer: RadioPlayer?

        let defaultsContext = TestDefaults.make()
        defer {
            TestDefaults.clean(
                defaultsContext.defaults,
                suiteName: defaultsContext.suiteName
            )
        }

        autoreleasepool {
            let settings = AppSettings(
                defaults: defaultsContext.defaults
            )

            var player: RadioPlayer? = RadioPlayer(
                settings: settings,
                artworkService: ArtworkService()
            )

            weakPlayer = player
            player?.currentStation = makeTestStation()
            player?.player = AVPlayer()
            player?.state = .playing
            player?.handlePlaybackFailure()

            XCTAssertEqual(
                player?.state,
                .reconnecting
            )
            XCTAssertNotNil(player?.reconnectTask)

            player = nil
        }

        XCTAssertNil(weakPlayer)
    }

    func testPauseDuringReconnectingRestartsStreamOnResume() {
        let context = makePlayer()
        defer { context.player.stop() }

        let station = makeTestStation()
        let oldPlayer = AVPlayer()

        context.player.currentStation = station
        context.player.player = oldPlayer
        context.player.state = .reconnecting

        context.player.pause()

        XCTAssertEqual(
            context.player.state,
            .paused
        )
        XCTAssertTrue(
            context.player.shouldRestartOnResume
        )

        context.player.resume()

        XCTAssertEqual(
            context.player.state,
            .connecting
        )
        XCTAssertFalse(
            context.player.shouldRestartOnResume
        )
        XCTAssertNotNil(context.player.player)
        XCTAssertFalse(
            context.player.player === oldPlayer
        )
    }

    func testPauseFromPlayingResumesSamePlayer() {
        let context = makePlayer()
        defer { context.player.stop() }

        let oldPlayer = AVPlayer()

        context.player.currentStation =
            makeTestStation()
        context.player.player = oldPlayer
        context.player.state = .playing

        context.player.pause()

        XCTAssertFalse(
            context.player.shouldRestartOnResume
        )

        let pausedPlayer = context.player.player
        context.player.resume()

        XCTAssertEqual(
            context.player.state,
            .playing
        )
        XCTAssertTrue(
            context.player.player === pausedPlayer
        )
    }

    func testToggleFromPlayingPauses() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation =
            makeTestStation()
        context.player.player = AVPlayer()
        context.player.state = .playing

        context.player.toggle()

        XCTAssertEqual(
            context.player.state,
            .paused
        )
    }

    func testToggleFromPausedResumes() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation =
            makeTestStation()
        context.player.player = AVPlayer()
        context.player.state = .paused

        context.player.toggle()

        XCTAssertEqual(
            context.player.state,
            .playing
        )
    }

    func testToggleFromFailedRetries() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation =
            makeTestStation()
        context.player.player = AVPlayer()
        context.player.state = .failed

        context.player.toggle()

        XCTAssertEqual(
            context.player.state,
            .connecting
        )
        XCTAssertNotNil(context.player.player)
    }

    func testToggleWithoutStationDoesNothing() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation = nil
        context.player.state = .stopped

        context.player.toggle()

        XCTAssertEqual(
            context.player.state,
            .stopped
        )
        XCTAssertNil(context.player.player)
    }

    func testRetryWithoutStationStopsAndClearsTasks() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation = nil
        context.player.state = .failed
        context.player.reconnectAttempts = 2

        context.player.retry()

        XCTAssertEqual(
            context.player.state,
            .stopped
        )
        XCTAssertEqual(
            context.player.reconnectAttempts,
            0
        )
        XCTAssertNil(context.player.reconnectTask)
        XCTAssertNil(context.player.stallTask)
    }

    func testPlayResetsReconnectAndPendingSystemResume() {
        let context = makePlayer()
        defer { context.player.stop() }

        let station = makeTestStation()

        context.player.currentStation = nil
        context.player.reconnectAttempts = 2
        context.player.shouldResumeAfterSystemPause = true
        context.player.state = .failed

        context.player.play(
            station: station
        )

        XCTAssertEqual(
            context.player.state,
            .connecting
        )
        XCTAssertEqual(
            context.player.currentStation?.id,
            station.id
        )
        XCTAssertEqual(
            context.player.reconnectAttempts,
            0
        )
        XCTAssertFalse(
            context.player.shouldResumeAfterSystemPause
        )
        XCTAssertNotNil(context.player.player)
    }

    func testPauseWithoutStationIsNoOp() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation = nil
        context.player.player = AVPlayer()
        context.player.state = .playing

        context.player.pause()

        XCTAssertEqual(
            context.player.state,
            .playing
        )
    }

    func testResumeAfterSystemPauseWithoutStationStops() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation = nil
        context.player.state = .paused
        context.player.shouldResumeAfterSystemPause = true

        context.player.resumeAfterSystemPause()

        XCTAssertEqual(
            context.player.state,
            .stopped
        )
        XCTAssertFalse(
            context.player.shouldResumeAfterSystemPause
        )
    }

    func testStopClearsPendingSystemResumeFlag() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation =
            makeTestStation()
        context.player.player = AVPlayer()
        context.player.state = .playing

        context.player.pauseForSystem()
        XCTAssertTrue(
            context.player.shouldResumeAfterSystemPause
        )

        context.player.stop()

        XCTAssertFalse(
            context.player.shouldResumeAfterSystemPause
        )
        XCTAssertEqual(
            context.player.state,
            .stopped
        )
    }

    func testHandleItemStatusUnknownTransitions() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.state = .buffering
        context.player.handleItemStatus(.unknown)
        XCTAssertEqual(
            context.player.state,
            .connecting
        )

        context.player.state = .paused
        context.player.handleItemStatus(.unknown)
        XCTAssertEqual(
            context.player.state,
            .paused
        )

        context.player.state = .failed
        context.player.handleItemStatus(.unknown)
        XCTAssertEqual(
            context.player.state,
            .failed
        )

        context.player.state = .reconnecting
        context.player.handleItemStatus(.unknown)
        XCTAssertEqual(
            context.player.state,
            .reconnecting
        )
    }

    func testHandleTimeControlStatusWaitingStartsBuffering() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation =
            makeTestStation()
        context.player.player = AVPlayer()
        context.player.state = .playing

        context.player.handleTimeControlStatus(
            .waitingToPlayAtSpecifiedRate
        )

        XCTAssertEqual(
            context.player.state,
            .buffering
        )
        XCTAssertNotNil(context.player.stallTask)

        context.player.cancelStallDetection()
        XCTAssertNil(context.player.stallTask)
    }

    func testHandleTimeControlStatusIgnoresTerminalStates() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation =
            makeTestStation()
        context.player.player = AVPlayer()

        context.player.state = .failed
        context.player.handleTimeControlStatus(.paused)
        XCTAssertEqual(
            context.player.state,
            .failed
        )
        context.player.handleTimeControlStatus(
            .waitingToPlayAtSpecifiedRate
        )
        XCTAssertEqual(
            context.player.state,
            .failed
        )

        context.player.state = .reconnecting
        context.player.handleTimeControlStatus(.paused)
        XCTAssertEqual(
            context.player.state,
            .reconnecting
        )
        context.player.handleTimeControlStatus(
            .waitingToPlayAtSpecifiedRate
        )
        XCTAssertEqual(
            context.player.state,
            .reconnecting
        )
    }

    func testPlaybackFailureChainExhaustsAttempts() {
        let context = makePlayer()
        defer { context.player.stop() }

        let station = makeTestStation()
        context.player.currentStation = station
        context.player.player = AVPlayer()
        context.player.state = .playing

        for attempt in 1...context.player.maxReconnectAttempts {
            context.player.handlePlaybackFailure()

            XCTAssertEqual(
                context.player.state,
                .reconnecting
            )
            XCTAssertEqual(
                context.player.reconnectAttempts,
                attempt
            )
            XCTAssertNotNil(
                context.player.reconnectTask
            )
        }

        context.player.handlePlaybackFailure()

        XCTAssertEqual(
            context.player.state,
            .failed
        )
        XCTAssertEqual(
            context.player.reconnectAttempts,
            context.player.maxReconnectAttempts
        )
        XCTAssertNil(context.player.player)
        XCTAssertNil(context.player.reconnectTask)
        XCTAssertEqual(
            context.player.currentStation?.id,
            station.id
        )
    }

    func testPlaybackFailureWithoutStationTearsDown() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation = nil
        context.player.player = AVPlayer()
        context.player.state = .playing

        context.player.handlePlaybackFailure()

        XCTAssertEqual(
            context.player.state,
            .failed
        )
        XCTAssertNil(context.player.player)
    }

    func testStallDetectionIgnoredUnlessBuffering() {
        let context = makePlayer()
        defer { context.player.stop() }

        context.player.currentStation =
            makeTestStation()
        context.player.state = .playing

        context.player.beginStallDetection()
        XCTAssertNil(context.player.stallTask)

        context.player.state = .stopped
        context.player.beginStallDetection()
        XCTAssertNil(context.player.stallTask)

        context.player.state = .buffering
        context.player.beginStallDetection()
        XCTAssertNotNil(context.player.stallTask)

        context.player.cancelStallDetection()
        XCTAssertNil(context.player.stallTask)
    }

    func testPlayerDeallocatesWhileStallDetectionScheduled() {
        weak var weakPlayer: RadioPlayer?

        let defaultsContext = TestDefaults.make()
        defer {
            TestDefaults.clean(
                defaultsContext.defaults,
                suiteName: defaultsContext.suiteName
            )
        }

        autoreleasepool {
            let settings = AppSettings(
                defaults: defaultsContext.defaults
            )

            var player: RadioPlayer? = RadioPlayer(
                settings: settings,
                artworkService: ArtworkService()
            )

            weakPlayer = player
            player?.currentStation = makeTestStation()
            player?.player = AVPlayer()
            player?.state = .buffering
            player?.beginStallDetection()

            XCTAssertNotNil(player?.stallTask)

            player = nil
        }

        XCTAssertNil(weakPlayer)
    }
}

@MainActor
final class NotificationServiceTests: XCTestCase {

    func testAuthorizationStatusDefaultsToNotDetermined() {
        let defaultsContext = TestDefaults.make()
        defer {
            TestDefaults.clean(
                defaultsContext.defaults,
                suiteName: defaultsContext.suiteName
            )
        }

        let settings = AppSettings(
            defaults: defaultsContext.defaults
        )
        let player = RadioPlayer(
            settings: settings,
            artworkService: ArtworkService()
        )
        defer { player.stop() }

        let service = NotificationService(
            player: player,
            settings: settings
        )

        XCTAssertEqual(
            service.authorizationStatus,
            .notDetermined
        )
    }

    func testNotificationServiceDeallocatesAfterStart()
        async {
        let defaultsContext = TestDefaults.make()
        defer {
            TestDefaults.clean(
                defaultsContext.defaults,
                suiteName: defaultsContext.suiteName
            )
        }

        let settings = AppSettings(
            defaults: defaultsContext.defaults
        )
        settings.notificationsEnabled = false

        let player = RadioPlayer(
            settings: settings,
            artworkService: ArtworkService()
        )
        defer { player.stop() }

        weak var weakService: NotificationService?

        autoreleasepool {
            var service: NotificationService? =
                NotificationService(
                    player: player,
                    settings: settings
                )

            weakService = service
            service?.start()
            service = nil
        }

        try? await Task.sleep(
            nanoseconds: 50_000_000
        )

        XCTAssertNil(weakService)
    }
}

@MainActor
final class AppSettingsTests: XCTestCase {

    func testDefaultsAndSanitization() {
        let context = TestDefaults.make()
        defer {
            TestDefaults.clean(
                context.defaults,
                suiteName: context.suiteName
            )
        }

        context.defaults.set(
            "  last-id  ",
            forKey: "lastStationID"
        )
        context.defaults.set(
            [" a ", "a", "", "b", "c", "d"],
            forKey: "recentStationIDs"
        )
        context.defaults.set(
            ["x", "x", " ", "y"],
            forKey: "favoriteStationIDs"
        )

        let settings = AppSettings(
            defaults: context.defaults
        )

        XCTAssertEqual(
            settings.lastStationID,
            "last-id"
        )
        XCTAssertEqual(
            settings.recentStationIDs,
            ["a", "b", "c"]
        )
        XCTAssertEqual(
            settings.favoriteStationIDs,
            ["x", "y"]
        )
        XCTAssertEqual(settings.volume, 1.0)
        XCTAssertFalse(settings.isMuted)
        XCTAssertTrue(settings.notificationsEnabled)
        XCTAssertEqual(
            settings.playerLayout,
            .classic
        )
        XCTAssertFalse(
            settings.restoreLastStationOnLaunch
        )

        settings.volume = 0.4

        let reloaded = AppSettings(
            defaults: context.defaults
        )

        XCTAssertEqual(
            reloaded.volume,
            0.4,
            accuracy: 0.0001
        )
    }

    func testVolumeHandlesNaNAndInfinity() {
        let context = TestDefaults.make()
        defer {
            TestDefaults.clean(
                context.defaults,
                suiteName: context.suiteName
            )
        }

        context.defaults.set(
            Double.nan,
            forKey: "volume"
        )

        let settings = AppSettings(
            defaults: context.defaults
        )

        XCTAssertFalse(settings.volume.isNaN)
        XCTAssertEqual(settings.volume, 1.0)

        settings.volume = .infinity
        XCTAssertEqual(settings.volume, 1.0)

        settings.volume = -.infinity
        XCTAssertEqual(settings.volume, 0.0)

        settings.volume = .nan
        XCTAssertFalse(settings.volume.isNaN)
        XCTAssertEqual(settings.volume, 1.0)
    }

    func testSetterSanitizesAndPersistsIDs() {
        let context = TestDefaults.make()
        defer {
            TestDefaults.clean(
                context.defaults,
                suiteName: context.suiteName
            )
        }

        let settings = AppSettings(
            defaults: context.defaults
        )

        settings.lastStationID = "  id-1  "
        settings.recentStationIDs = [
            " a ", "a", "", "b", "c", "d"
        ]
        settings.favoriteStationIDs = [
            " x ", "x", "", "y"
        ]

        XCTAssertEqual(
            settings.lastStationID,
            "id-1"
        )
        XCTAssertEqual(
            settings.recentStationIDs,
            ["a", "b", "c"]
        )
        XCTAssertEqual(
            settings.favoriteStationIDs,
            ["x", "y"]
        )

        let reloaded = AppSettings(
            defaults: context.defaults
        )

        XCTAssertEqual(
            reloaded.lastStationID,
            "id-1"
        )
        XCTAssertEqual(
            reloaded.recentStationIDs,
            ["a", "b", "c"]
        )
        XCTAssertEqual(
            reloaded.favoriteStationIDs,
            ["x", "y"]
        )
    }

    func testInvalidStoredTypesFallBackToDefaults() {
        let context = TestDefaults.make()
        defer {
            TestDefaults.clean(
                context.defaults,
                suiteName: context.suiteName
            )
        }

        context.defaults.set(
            "not-an-array",
            forKey: "recentStationIDs"
        )
        context.defaults.set(
            "not-an-array",
            forKey: "favoriteStationIDs"
        )
        context.defaults.set(
            "loud",
            forKey: "volume"
        )
        context.defaults.set(
            "invalid-layout",
            forKey: "playerLayout"
        )

        let settings = AppSettings(
            defaults: context.defaults
        )

        XCTAssertTrue(settings.recentStationIDs.isEmpty)
        XCTAssertTrue(settings.favoriteStationIDs.isEmpty)
        XCTAssertEqual(settings.volume, 1.0)
        XCTAssertEqual(settings.playerLayout, .classic)
    }

    func testSettingsRoundTrip() {
        let context = TestDefaults.make()
        defer {
            TestDefaults.clean(
                context.defaults,
                suiteName: context.suiteName
            )
        }

        let settings = AppSettings(
            defaults: context.defaults
        )

        settings.playerLayout = .compact
        settings.isMuted = true
        settings.notificationsEnabled = false
        settings.restoreLastStationOnLaunch = true

        let reloaded = AppSettings(
            defaults: context.defaults
        )

        XCTAssertEqual(reloaded.playerLayout, .compact)
        XCTAssertTrue(reloaded.isMuted)
        XCTAssertFalse(reloaded.notificationsEnabled)
        XCTAssertTrue(reloaded.restoreLastStationOnLaunch)
    }

    func testAppSettingsDeallocates() {
        weak var weakSettings: AppSettings?

        let context = TestDefaults.make()
        defer {
            TestDefaults.clean(
                context.defaults,
                suiteName: context.suiteName
            )
        }

        autoreleasepool {
            var settings: AppSettings? = AppSettings(
                defaults: context.defaults
            )

            weakSettings = settings
            settings = nil
        }

        XCTAssertNil(weakSettings)
    }
}

@MainActor
final class AppDelegateLifecycleTests: XCTestCase {

    func testAppDelegateDeallocates() {
        weak var weakDelegate: AppDelegate?

        autoreleasepool {
            var delegate: AppDelegate? = AppDelegate()
            weakDelegate = delegate
            delegate = nil
        }

        XCTAssertNil(weakDelegate)
    }
}
