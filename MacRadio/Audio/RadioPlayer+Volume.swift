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

        settings.volume = value
    }


    func toggleMute() {

        settings.isMuted.toggle()
    }


    func applyVolume() {

        guard let player else {

            return
        }


        if settings.isMuted {

            player.volume = 0

        } else {

            player.volume = Float(
                settings.volume
            )
        }
    }
}
