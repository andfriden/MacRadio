//
//  AppDelegate.swift
//  MacRadio
//

import Cocoa
import SwiftUI
import Combine

final class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!

    let appState = AppState.shared

    private var cancellable: AnyCancellable?

    private var workspaceObservers: [NSObjectProtocol] = []
    private var distributedObservers: [NSObjectProtocol] = []

    private var shouldResumeAfterSystemPause = false

    private var lastPopoverFrame: NSRect?
    private var settingsWindowObserver: NSObjectProtocol?

    func applicationDidFinishLaunching(
        _ notification: Notification
    ) {
        setupMenuBar()
        setupPopover()
        observePlayerState()
        observeSystemEvents()
        observeSettingsWindow()
    }

    func applicationWillTerminate(
        _ notification: Notification
    ) {
        removeSystemObservers()

        if let settingsWindowObserver {
            NotificationCenter.default.removeObserver(
                settingsWindowObserver
            )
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

        popover.contentSize = NSSize(
            width: 320,
            height: 420
        )

        popover.contentViewController =
            NSHostingController(
                rootView:
                    MenuBarView()
                        .environmentObject(appState)
            )
    }

    @objc
    private func togglePopover() {
        guard let button = statusItem.button else {
            return
        }

        if popover.isShown {
            lastPopoverFrame =
                popover.contentViewController?.view.window?.frame

            popover.performClose(nil)
        } else {
            popover.show(
                relativeTo: button.bounds,
                of: button,
                preferredEdge: .minY
            )

            lastPopoverFrame =
                popover.contentViewController?.view.window?.frame
        }
    }

    // MARK: - Settings Window

    private func observeSettingsWindow() {
        settingsWindowObserver =
            NotificationCenter.default.addObserver(
                forName: NSWindow.didBecomeKeyNotification,
                object: nil,
                queue: .main
            ) { [weak self] notification in
                guard let self,
                      let window = notification.object as? NSWindow else {
                    return
                }

                self.positionSettingsWindow(
                    window
                )
            }
    }

    private func positionSettingsWindow(
        _ window: NSWindow
    ) {
        guard window !== popover.contentViewController?.view.window else {
            return
        }

        guard isSettingsWindow(window) else {
            return
        }

        guard let popoverFrame = lastPopoverFrame else {
            return
        }

        let screenFrame =
            window.screen?.visibleFrame
            ?? NSScreen.main?.visibleFrame

        guard let screenFrame else {
            return
        }

        let spacing: CGFloat = 6

        let rightOrigin = NSPoint(
            x: popoverFrame.maxX + spacing,
            y: popoverFrame.maxY - window.frame.height
        )

        let leftOrigin = NSPoint(
            x: popoverFrame.minX
                - spacing
                - window.frame.width,
            y: popoverFrame.maxY - window.frame.height
        )

        let fitsRight =
            rightOrigin.x + window.frame.width
                <= screenFrame.maxX

        let origin = fitsRight
            ? rightOrigin
            : leftOrigin

        let clampedX = min(
            max(
                origin.x,
                screenFrame.minX
            ),
            screenFrame.maxX - window.frame.width
        )

        let clampedY = min(
            max(
                origin.y,
                screenFrame.minY
            ),
            screenFrame.maxY - window.frame.height
        )

        window.setFrameOrigin(
            NSPoint(
                x: clampedX,
                y: clampedY
            )
        )
    }

    private func isSettingsWindow(
        _ window: NSWindow
    ) -> Bool {
        let title = window.title
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            .lowercased()

        return !title.isEmpty && title.contains("settings")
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
                self?.handleSystemPause()
            }

        let didWakeObserver =
            workspaceCenter.addObserver(
                forName: NSWorkspace.didWakeNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                self?.handleSystemResume()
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
                self?.handleSystemPause()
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
                self?.handleSystemResume()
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
        guard !shouldResumeAfterSystemPause else {
            return
        }

        guard appState.player.state == .playing else {
            return
        }

        shouldResumeAfterSystemPause = true
        appState.player.pause()
    }

    private func handleSystemResume() {
        guard shouldResumeAfterSystemPause else {
            return
        }

        shouldResumeAfterSystemPause = false

        guard appState.player.state == .paused else {
            return
        }

        appState.player.resumeAfterSystemPause()
    }

    // MARK: - Menu Bar Icon

    private var iconColor: NSColor {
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
            return .white
        }
    }

    private func updateMenuBarIcon() {
        guard let button = statusItem.button,
              let image = NSImage(
                  named: "MacRadioSignal"
              ) else {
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

        button.image = coloredImage
        button.imagePosition = .imageOnly
    }
}
