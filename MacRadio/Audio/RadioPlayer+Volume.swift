//
//  RadioPlayer+Volume.swift
//  MacRadio
//

import Foundation
import AVFoundation


extension RadioPlayer {

    // MARK: - Volume


    func setVolume(
        _ value: Double
    ) {
        settings.volume = AppSettings.clampedVolume(value)
        applyVolume()
    }


    func toggleMute() {
        settings.isMuted.toggle()
        applyVolume()
    }


    func applyVolume() {
        guard let player else {
            return
        }

        player.volume = settings.isMuted
            ? 0
            : Float(AppSettings.clampedVolume(settings.volume))
    }
}
