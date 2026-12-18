//
//  AppDelegate.swift
//  MacRadio
//

import Cocoa
import SwiftUI
import Combine

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!

    private lazy var appState = AppState.shared

    private var cancellable: AnyCancellable?
    private var popoverSizeObservation: NSKeyValueObservation?

    private var workspaceObservers: [NSObjectProtocol] = []
    private var distributedObservers: [NSObjectProtocol] = []

    func applicationDidFinishLaunching(
        _ notification: Notification
    ) {
        guard !Self.isRunningTests else {
            return
        }

        setupMenuBar()
        setupPopover()
        observePlayerState()
        observeSystemEvents()
    }

    private static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment[
            "XCTestConfigurationFilePath"
        ] != nil
            || NSClassFromString("XCTestCase") != nil
    }

    func applicationWillTerminate(
        _ notification: Notification
    ) {
        removeSystemObservers()

        cancellable?.cancel()
        cancellable = nil

        popoverSizeObservation?.invalidate()
        popoverSizeObservation = nil

        popover?.performClose(nil)

        if statusItem != nil {
            NSStatusBar.system.removeStatusItem(
                statusItem
            )
            statusItem = nil
        }
    }

    // MARK: - Menu Bar

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(
            withLength: NSStatusItem.variableLength
        )

        if let button = statusItem.button {
            button.action = #selector(togglePopover)
            button.target = self
        }

        updateMenuBarIcon()
    }

    private func setupPopover() {
        popover = NSPopover()
        popover.behavior = .semitransient

        let hostingController = NSHostingController(
            rootView:
                MenuBarView()
                    .environmentObject(appState)
        )
        hostingController.sizingOptions = [
            .preferredContentSize
        ]

        popover.contentViewController = hostingController

        updatePopoverContentSize(
            hostingController.preferredContentSize
        )

        popoverSizeObservation =
            hostingController.observe(
                \.preferredContentSize,
                options: [.new]
            ) { [weak self] controller, _ in
                let size = controller.preferredContentSize

                Task { @MainActor [weak self] in
                    self?.updatePopoverContentSize(size)
                }
            }
    }

    private func updatePopoverContentSize(
        _ preferredSize: NSSize
    ) {
        guard let popover else {
            return
        }

        let width: CGFloat = 320
        let fallbackHeight: CGFloat = 420
        let height = preferredSize.height > 0
            ? preferredSize.height
            : fallbackHeight

        let screenHeight =
            NSScreen.main?.visibleFrame.height
            ?? 900

        let newSize = NSSize(
            width: width,
            height: min(height, screenHeight - 48)
        )

        if popover.contentSize != newSize {
            popover.contentSize = newSize
        }
    }

    @objc
    private func togglePopover() {
        guard let button = statusItem.button else {
            return
        }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(
                relativeTo: button.bounds,
                of: button,
                preferredEdge: .minY
            )
        }
    }

    // MARK: - Player State

    private func observePlayerState() {
        cancellable =
            appState.player.$state
                .receive(on: DispatchQueue.main)
                .sink { [weak self] _ in
                    self?.updateMenuBarIcon()
                }
    }

    // MARK: - System Events

    private func observeSystemEvents() {
        let workspaceCenter =
            NSWorkspace.shared.notificationCenter

        let willSleepObserver =
            workspaceCenter.addObserver(
                forName: NSWorkspace.willSleepNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.handleSystemPause()
                }
            }

        let didWakeObserver =
            workspaceCenter.addObserver(
                forName: NSWorkspace.didWakeNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.handleSystemResume()
                }
            }

        workspaceObservers = [
            willSleepObserver,
            didWakeObserver
        ]

        let distributedCenter =
            DistributedNotificationCenter.default()

        let screenLockedObserver =
            distributedCenter.addObserver(
                forName:
                    Notification.Name(
                        "com.apple.screenIsLocked"
                    ),
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.handleSystemPause()
                }
            }

        let screenUnlockedObserver =
            distributedCenter.addObserver(
                forName:
                    Notification.Name(
                        "com.apple.screenIsUnlocked"
                    ),
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.handleSystemResume()
                }
            }

        distributedObservers = [
            screenLockedObserver,
            screenUnlockedObserver
        ]
    }

    private func removeSystemObservers() {
        let workspaceCenter =
            NSWorkspace.shared.notificationCenter

        for observer in workspaceObservers {
            workspaceCenter.removeObserver(
                observer
            )
        }

        workspaceObservers.removeAll()

        let distributedCenter =
            DistributedNotificationCenter.default()

        for observer in distributedObservers {
            distributedCenter.removeObserver(
                observer
            )
        }

        distributedObservers.removeAll()
    }

    private func handleSystemPause() {
        appState.player.pauseForSystem()
    }

    private func handleSystemResume() {
        appState.player
            .resumeAfterSystemPauseIfNeeded()
    }

    // MARK: - Menu Bar Icon

    private var iconColor: NSColor? {
        switch appState.player.state {
        case .playing:
            return .systemGreen

        case .connecting,
             .buffering,
             .reconnecting:
            return .systemBlue

        case .failed:
            return .systemRed

        case .paused,
             .stopped:
            return nil
        }
    }

    private func updateMenuBarIcon() {
        guard let button = statusItem.button,
              let image = NSImage(
                  named: "MacRadioSignal"
              ) else {
            return
        }

        button.contentTintColor = nil

        guard let iconColor else {
            let templateImage =
                image.copy() as? NSImage ?? image

            templateImage.isTemplate = true
            button.image = templateImage
            button.imagePosition = .imageOnly

            return
        }

        let coloredImage =
            NSImage(
                size: image.size
            )

        coloredImage.lockFocus()

        iconColor.setFill()

        let rect =
            NSRect(
                origin: .zero,
                size: image.size
            )

        rect.fill(
            using: .sourceOver
        )

        image.draw(
            in: rect,
            from: .zero,
            operation: .destinationIn,
            fraction: 1.0
        )

        coloredImage.unlockFocus()

        coloredImage.isTemplate = false

        button.image = coloredImage
        button.imagePosition = .imageOnly
    }
}
