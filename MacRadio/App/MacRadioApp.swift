//
//  MacRadioApp.swift
//  MacRadio
//

import AppKit

@main
@MainActor
enum MacRadioApplication {

    private static let appDelegate = AppDelegate()

    static func main() {
        let application = NSApplication.shared

        application.setActivationPolicy(.accessory)
        application.delegate = appDelegate
        application.run()
    }
}
