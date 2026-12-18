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

    private var cancellables = Set<AnyCancellable>()
    private var popoverSizeObservation: NSKeyValueObservation?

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
        cancellables.removeAll()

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

        updateMenuBarIcon(for: appState.player.state)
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
        appState.player.$state
            .sink { [weak self] state in
                self?.updateMenuBarIcon(for: state)
            }
            .store(in: &cancellables)
    }

    // MARK: - System Events

    private func observeSystemEvents() {
        let workspaceCenter =
            NSWorkspace.shared.notificationCenter
        let distributedCenter =
            DistributedNotificationCenter.default()

        workspaceCenter.publisher(
            for: NSWorkspace.willSleepNotification
        )
        .merge(
            with: distributedCenter.publisher(
                for: Notification.Name(
                    "com.apple.screenIsLocked"
                )
            )
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] _ in
            self?.handleSystemPause()
        }
        .store(in: &cancellables)

        workspaceCenter.publisher(
            for: NSWorkspace.didWakeNotification
        )
        .merge(
            with: distributedCenter.publisher(
                for: Notification.Name(
                    "com.apple.screenIsUnlocked"
                )
            )
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] _ in
            self?.handleSystemResume()
        }
        .store(in: &cancellables)
    }

    private func handleSystemPause() {
        appState.player.pauseForSystem()
    }

    private func handleSystemResume() {
        appState.player
            .resumeAfterSystemPauseIfNeeded()
    }

    // MARK: - Menu Bar Icon

    private func iconColor(
        for state: PlayerState
    ) -> NSColor? {
        switch state {
        case .playing:
            return .systemGreen

        case .connecting:
            return .systemBlue

        case .buffering,
             .reconnecting:
            return .systemYellow

        case .failed:
            return .systemRed

        case .paused,
             .stopped:
            return nil
        }
    }

    private func updateMenuBarIcon(
        for state: PlayerState
    ) {
        guard let button = statusItem.button,
              let image = NSImage(
                  named: "MacRadioSignal"
              ) else {
            return
        }

        button.contentTintColor = nil
        button.imagePosition = .imageOnly

        guard let iconColor = iconColor(for: state) else {
            let templateImage =
                image.copy() as? NSImage ?? image

            templateImage.isTemplate = true
            button.image = templateImage

            return
        }

        button.image = coloredImage(
            from: image,
            color: iconColor
        )
    }

    private func coloredImage(
        from image: NSImage,
        color: NSColor
    ) -> NSImage {
        let coloredImage = NSImage(
            size: image.size
        )

        coloredImage.lockFocus()

        color.setFill()

        let rect = NSRect(
            origin: .zero,
            size: image.size
        )

        rect.fill(using: .sourceOver)

        image.draw(
            in: rect,
            from: .zero,
            operation: .destinationIn,
            fraction: 1.0
        )

        coloredImage.unlockFocus()

        coloredImage.isTemplate = false

        return coloredImage
    }

}
