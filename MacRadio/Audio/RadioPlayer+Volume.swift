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

        settings.volume = min(
            max(value, 0),
            1
        )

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


        if settings.isMuted {

            player.volume = 0

        } else {

            let clampedVolume = min(
                max(settings.volume, 0),
                1
            )

            player.volume = Float(
                clampedVolume
            )
        }
    }
}
