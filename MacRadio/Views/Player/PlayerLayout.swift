//
//  PlayerLayout.swift
//  MacRadio
//

import Foundation


enum PlayerLayout: String, CaseIterable, Identifiable {

    case classic
    case compact


    var id: String {
        rawValue
    }


    var title: String {

        switch self {

        case .classic:
            return "Classic"

        case .compact:
            return "Compact"
        }
    }
}
