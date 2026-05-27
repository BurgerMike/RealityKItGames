//
//  ParticleEffects.swift
//  RealityEsceneTest
//
//  Created by Miguel Carlos Elizondo Martinez on 26/05/26.
//

// ParticleEffects.swift
// RealitySceneTest
//
// Four particle effects — each demonstrates a different
// ParticleEmitterComponent configuration.
// Same cleanup pattern as PhysicsObjects.swift

import RealityKit
import SwiftUI

// MARK: - Particle Mode

enum ParticleMode: CaseIterable {
    case rain
    case snow
    case fire
    case sparks

    var label: String {
        switch self {
        case .rain:   return "🌧  Rain"
        case .snow:   return "❄️  Snow"
        case .fire:   return "🔥  Fire"
        case .sparks: return "✨  Sparks"
        }
    }

    var hint: String {
        switch self {
        case .rain:   return "ParticleEmitter — plane, high birthRate, gravity"
        case .snow:   return "ParticleEmitter — plane, low gravity, slow drift"
        case .fire:   return "ParticleEmitter — sphere, upward, color fade"
        case .sparks: return "ParticleEmitter — point burst, high velocity"
        }
    }
}

// MARK: - Mode 1: Rain

@MainActor
func setupRain(in content: any RealityViewContentProtocol) -> [Entity] {
    let emitter = Entity()
    emitter.position = [0, 8, 0]

    var particles = ParticleEmitterComponent()
    particles.emitterShape          = .plane
    particles.emitterShapeSize      = [20, 0, 20]
    particles.mainEmitter.birthRate = 400
    particles.mainEmitter.lifeSpan  = 2.0
    particles.mainEmitter.size      = 0.04
    particles.mainEmitter.acceleration = [0, -15, 0]
    particles.mainEmitter.stretchFactor = 6
    particles.mainEmitter.color = .constant(.single(.init(
        red: 0.7, green: 0.85, blue: 1.0, alpha: 0.6
    )))

    emitter.components.set(particles)
    content.add(emitter)

    print("✅ Rain started")
    return [emitter]
}

// MARK: - Mode 2: Snow

@MainActor
func setupSnow(in content: any RealityViewContentProtocol) -> [Entity] {
    let emitter = Entity()
    emitter.position = [0, 8, 0]

    var particles = ParticleEmitterComponent()
    particles.emitterShape          = .plane
    particles.emitterShapeSize      = [20, 0, 20]
    particles.mainEmitter.birthRate = 80
    particles.mainEmitter.lifeSpan  = 6.0
    particles.mainEmitter.size      = 0.08
    // Low gravity — floats down slowly
    particles.mainEmitter.acceleration = [0, -1.5, 0]
    particles.mainEmitter.stretchFactor = 0
    particles.mainEmitter.color = .constant(.single(.init(
        red: 1.0, green: 1.0, blue: 1.0, alpha: 0.9
    )))

    emitter.components.set(particles)
    content.add(emitter)

    print("✅ Snow started")
    return [emitter]
}

// MARK: - Mode 3: Fire

@MainActor
func setupFire(in content: any RealityViewContentProtocol) -> [Entity] {
    var entities: [Entity] = []

    // Base glow — PointLight simulates fire light on walls
    let light = Entity()
    light.position = [0, 0.5, 0]
    var pointLight = PointLightComponent()
    pointLight.color     = .init(red: 1.0, green: 0.4, blue: 0.1, alpha: 1.0)
    pointLight.intensity = 3000
    pointLight.attenuationRadius = 8
    light.components.set(pointLight)
    content.add(light)
    entities.append(light)
    
    let fireball = ModelEntity(
        mesh: .generateSphere(radius: 0.2),
        materials: [{
            var m = PhysicallyBasedMaterial()
            m.baseColor  = .init(tint: .init(red: 1.0, green: 0.3, blue: 0.0, alpha: 1.0))
            m.roughness  = .init(floatLiteral: 0.0)
            m.metallic   = .init(floatLiteral: 0.0)
            m.emissiveColor = .init(color: .init(red: 1.0, green: 0.3, blue: 0.0, alpha: 1.0))
            m.emissiveIntensity = 2.0
            return m
        }()]
    )
    fireball.position = [0, 0.3, 0]
    content.add(fireball)
    entities.append(fireball)

    // Fire emitter — sphere shape, particles go up
    let emitter = Entity()
    emitter.position = [0, 0.3, 0]

    var particles = ParticleEmitterComponent()
    particles.emitterShape          = .sphere
    particles.emitterShapeSize      = [0.3, 0.3, 0.3]
    particles.mainEmitter.birthRate = 200
    particles.mainEmitter.lifeSpan  = 1.2
    particles.mainEmitter.size      = 0.15
    // Upward — fire rises
    particles.mainEmitter.acceleration = [0, 3, 0]
    particles.mainEmitter.stretchFactor = 2
    // Orange → yellow fade
    particles.mainEmitter.color = .evolving(
        start: .single(.init(red: 1.0, green: 0.3, blue: 0.0, alpha: 1.0)),
        end:   .single(.init(red: 1.0, green: 0.9, blue: 0.0, alpha: 0.0))
    )

    emitter.components.set(particles)
    content.add(emitter)
    entities.append(emitter)

    // Smoke emitter — above fire
    let smokeEmitter = Entity()
    smokeEmitter.position = [0, 1.5, 0]

    var smoke = ParticleEmitterComponent()
    smoke.emitterShape          = .sphere
    smoke.emitterShapeSize      = [0.2, 0.2, 0.2]
    smoke.mainEmitter.birthRate = 30
    smoke.mainEmitter.lifeSpan  = 3.0
    smoke.mainEmitter.size      = 0.3
    smoke.mainEmitter.acceleration = [0, 1, 0]
    smoke.mainEmitter.color = .constant(.single(.init(
        red: 0.3, green: 0.3, blue: 0.3, alpha: 0.2
    )))

    smokeEmitter.components.set(smoke)
    content.add(smokeEmitter)
    entities.append(smokeEmitter)

    print("✅ Fire started")
    return entities
}

// MARK: - Mode 4: Sparks

@MainActor
func setupSparks(in content: any RealityViewContentProtocol) -> [Entity] {
    let emitter = Entity()
    emitter.position = [0, 1, 0]

    var particles = ParticleEmitterComponent()
    particles.emitterShape          = .sphere
    particles.emitterShapeSize      = [0.1, 0.1, 0.1]
    // Burst — high birthRate, short lifeSpan
    particles.mainEmitter.birthRate = 600
    particles.mainEmitter.lifeSpan  = 1.5
    particles.mainEmitter.size      = 0.03
    particles.mainEmitter.acceleration = [0, -5, 0]
    particles.mainEmitter.stretchFactor = 4
    // White → orange fade
    particles.mainEmitter.color = .evolving(
        start: .single(.init(red: 1.0, green: 1.0, blue: 0.8, alpha: 1.0)),
        end:   .single(.init(red: 1.0, green: 0.4, blue: 0.0, alpha: 0.0))
    )

    emitter.components.set(particles)
    content.add(emitter)

    print("✅ Sparks started")
    return [emitter]
}
