//
//  SceneMode.swift
//  RealityEsceneTest
//
//  Created by Miguel Carlos Elizondo Martinez on 25/05/26.
//

import Foundation

enum SceneMode: Hashable {
    case audioMovement
    case fisica
    case particles
}

extension SceneMode {
    var overlayTitle: String {
        switch self {
        case .audioMovement: return "🔊 SPATIAL AUDIO"
        case .fisica:        return "🎮 PHYSICS"
        case .particles:     return "✨ PARTICLES"
        }
    }
}
