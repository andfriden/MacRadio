//
//  PlayerState.swift
//  MacRadio
//

import Foundation


enum PlayerState {

    case stopped
    case connecting
    case buffering
    case playing
    case paused
    case reconnecting
    case failed

    var isConnecting: Bool {
        switch self {
        case .connecting,
             .buffering,
             .reconnecting:
            return true

        case .stopped,
             .playing,
             .paused,
             .failed:
            return false
        }
    }

    var isActive: Bool {
        self == .playing || isConnecting
    }
}
