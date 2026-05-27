//
//  PhysicsObjects.swift
//  RealityEsceneTest
//
//  Created by Miguel Carlos Elizondo Martinez on 26/05/26.
//

// PhysicsObjects.swift
// RealitySceneTest
//
// Three physics demos — each mode creates and cleans up its own entities.
// Audio volume scales with collision impulse on all modes.

import RealityKit
import SwiftUI

// MARK: - Demo Mode

enum DemoMode: CaseIterable {
    case balls
    case breakable
    case tower
    case towerStress

    var label: String {
        switch self {
        case .balls:        return "⚽  Mass & Bounce"
        case .breakable:    return "💥  Breakable Glass"
        case .tower:        return "🏗  Tower Collapse"
        case .towerStress:  return "⚡  Stress Test — LOD"
        }
    }

    var hint: String {
        switch self {
        case .balls:        return "3 balls — different mass, same drop"
        case .breakable:    return "Glass sphere — breaks on hard impact"
        case .tower:        return "3 towers — ball rolls through all"
        case .towerStress:  return "Mini cubes at RealityKit limit — LOD active"
        }
    }
}

// MARK: - Mode 1: Balls

@MainActor
func setupBalls(
    in content: any RealityViewContentProtocol,
    audioResource: AudioFileResource?
) -> [Entity] {

    let configs: [(color: NSColor, radius: Float, mass: Float, pos: SIMD3<Float>)] = [
        (.systemRed,   0.20, 0.5, [-2.5, 5, 0]),
        (.white,       0.30, 2.0, [   0, 6, 0]),
        (.systemBlue,  0.40, 8.0, [ 2.5, 7, 0])
    ]

    var entities: [Entity] = []

    for config in configs {
        var mat = PhysicallyBasedMaterial()
        mat.baseColor = .init(tint: config.color)
        mat.roughness = .init(floatLiteral: 0.3)
        mat.metallic  = .init(floatLiteral: 0.5)

        let ball = ModelEntity(
            mesh: .generateSphere(radius: config.radius),
            materials: [mat]
        )
        ball.position = config.pos

        ball.components.set(CollisionComponent(
            shapes: [.generateSphere(radius: config.radius)]
        ))

        var physics = PhysicsBodyComponent(
            shapes: [.generateSphere(radius: config.radius)],
            mass: config.mass,
            mode: .dynamic
        )
        // Lighter ball bounces more — heavier ball thuds
        physics.material = PhysicsMaterialResource.generate(
            staticFriction:  0.3,
            dynamicFriction: 0.2,
            restitution:     config.mass < 1.0 ? 0.85
                           : config.mass < 4.0 ? 0.50
                           :                     0.15
        )
        ball.components.set(physics)

        var spatial = SpatialAudioComponent()
        spatial.gain = -30
        spatial.distanceAttenuation = .rolloff(factor: 1.5)
        ball.components.set(spatial)

        content.add(ball)

        if let resource = audioResource {
            _ = content.subscribe(to: CollisionEvents.Began.self, on: ball) { event in
                Task { @MainActor in
                    // Volume scales with impulse — soft hit quiet, hard hit loud
                    let impulse = event.impulse
                    let gain = Double(-20) + Double(26) * min(Double(impulse) / 8.0, 1.0)
                    ball.components[SpatialAudioComponent.self]?.gain = gain
                    ball.playAudio(resource)
                }
            }
        }

        entities.append(ball)
    }

    return entities
}

// MARK: - Mode 2: Breakable Glass


@MainActor
func setupBreakable(
    in content: any RealityViewContentProtocol,
    softResource: AudioFileResource?,
    breakResource: AudioFileResource?,
    onFragmentCreated: @escaping (Entity) -> Void
) -> [Entity] {

    var entities: [Entity] = []

    var mat = PhysicallyBasedMaterial()
    mat.baseColor = .init(tint: .init(red: 0.3, green: 0.6, blue: 1.0, alpha: 1.0))
    mat.roughness = .init(floatLiteral: 0.0)
    mat.metallic  = .init(floatLiteral: 0.0)
    mat.blending  = .transparent(opacity: .init(floatLiteral: 0.35))

    let glass = ModelEntity(
        mesh: .generateSphere(radius: 0.4),
        materials: [mat]
    )
    glass.position = [0, 7, -1]

    glass.components.set(CollisionComponent(
        shapes: [.generateSphere(radius: 0.4)]
    ))

    var physics = PhysicsBodyComponent(
        shapes: [.generateSphere(radius: 0.4)],
        mass: 1.5,
        mode: .dynamic
    )
    physics.material = PhysicsMaterialResource.generate(
        staticFriction:  0.1,
        dynamicFriction: 0.1,
        restitution:     0.3
    )
    glass.components.set(physics)

    var spatial = SpatialAudioComponent()
    spatial.gain = 0
    spatial.distanceAttenuation = .rolloff(factor: 2)
    glass.components.set(spatial)

    content.add(glass)
    entities.append(glass)

    var broken = false

    _ = content.subscribe(to: CollisionEvents.Began.self, on: glass) { event in
        Task { @MainActor in
            let impulse = event.impulse

            if !broken && impulse > 6.0 {
                broken = true

                // Audio entity — invisible, stays alive until sound finishes
                // glass.removeFromParent() would cancel audio if played on glass
                let audioEntity = Entity()
                audioEntity.position = glass.position
                var audioSpatial = SpatialAudioComponent()
                audioSpatial.gain = 0
                audioEntity.components.set(audioSpatial)
                content.add(audioEntity)
                onFragmentCreated(audioEntity)
                if let r = breakResource { audioEntity.playAudio(r) }

                let origin = glass.position
                for _ in 0..<8 {
                    var fragMat = PhysicallyBasedMaterial()
                    fragMat.baseColor = .init(tint: .init(red: 0.4, green: 0.7, blue: 1.0, alpha: 1.0))
                    fragMat.roughness = .init(floatLiteral: 0.0)
                    fragMat.metallic  = .init(floatLiteral: 0.7)

                    let size = Float.random(in: 0.15...0.30)
                    let frag = ModelEntity(
                        mesh: .generateBox(size: size),
                        materials: [fragMat]
                    )
                    frag.position = origin + SIMD3<Float>(
                        Float.random(in: -0.2...0.2),
                        Float.random(in:  0.0...0.3),
                        Float.random(in: -0.2...0.2)
                    )

                    frag.components.set(CollisionComponent(
                        shapes: [.generateBox(size: [size, size, size])]
                    ))

                    var fragPhysics = PhysicsBodyComponent(
                        shapes: [.generateBox(size: [size, size, size])],
                        mass: 0.3,
                        mode: .dynamic
                    )
                    fragPhysics.material = PhysicsMaterialResource.generate(
                        staticFriction:  0.8,
                        dynamicFriction: 0.6,
                        restitution:     0.0
                    )
                    frag.components.set(fragPhysics)

                    content.add(frag)
                    onFragmentCreated(frag) // registers for cleanup on mode change

                    frag.applyLinearImpulse(
                        SIMD3<Float>(
                            Float.random(in: -2...2),
                            Float.random(in: 0.2...1.0),
                            Float.random(in: -2...2)
                        ),
                        relativeTo: nil
                    )
                }

                glass.removeFromParent()

            } else if !broken {
                if let r = softResource { glass.playAudio(r) }
            }
        }
    }

    return entities
}

// MARK: - Mode 3: Tower

@MainActor
func setupTower(
    in content: any RealityViewContentProtocol,
    audioResource: AudioFileResource?
) -> [Entity] {

    var entities: [Entity] = []

    // 3 towers at different Z positions — spread apart so they look distinct
    // Colors cycle per row so each tower has its own palette
    let towerPositions: [(x: Float, z: Float)] = [
        (x:  0.0, z: -1.0),   // frente centro
        (x: -0.25, z: -1.5),   // atrás izquierda
        (x:  0.5, z: -0.5)    // atrás derecha
    ]
    let boxSize: Float = 0.6

    for (towerIndex, towerZ) in towerPositions.enumerated() {
        for row in 0..<6 {
            // Each tower gets its own hue range so they read as 3 separate objects
            let hue = CGFloat(towerIndex) / 3.0 + CGFloat(row) / 18.0
            var mat = PhysicallyBasedMaterial()
            mat.baseColor = .init(tint: .init(
                hue:        hue.truncatingRemainder(dividingBy: 1.0),
                saturation: 0.7,
                brightness: 0.85,
                alpha:       1.0
            ))
            mat.roughness = .init(floatLiteral: 0.6)
            mat.metallic  = .init(floatLiteral: 0.2)

            let box = ModelEntity(
                mesh: .generateBox(size: boxSize),
                materials: [mat]
            )
            box.position = [
                towerZ.x,
                boxSize / 2 + Float(row) * (boxSize + 0.02),
                towerZ.z
            ]

            box.components.set(CollisionComponent(
                shapes: [.generateBox(size: [boxSize, boxSize, boxSize])]
            ))

            var physics = PhysicsBodyComponent(
                shapes: [.generateBox(size: [boxSize, boxSize, boxSize])],
                mass: 1.0,
                mode: .dynamic
            )
            physics.material = PhysicsMaterialResource.generate(
                staticFriction:  0.8,
                dynamicFriction: 0.6,
                restitution:     0.1
            )
            box.components.set(physics)

            var spatial = SpatialAudioComponent()
            spatial.gain = -40
            // Each tower's audio comes from its own Z position — audible difference
            spatial.distanceAttenuation = .rolloff(factor: 2)
            box.components.set(spatial)

            content.add(box)
            entities.append(box)

            if let resource = audioResource {
                _ = content.subscribe(to: CollisionEvents.Began.self, on: box) { event in
                    Task { @MainActor in
                        let impulse = event.impulse
                        guard impulse > 0.5 else { return }
                        let gain = Double(-20) + Double(20) * min(Double(impulse) / 5.0, 1.0)
                        box.components[SpatialAudioComponent.self]?.gain = gain
                        box.playAudio(resource)
                    }
                }
            }
        }
    }

    // Ball starts in front, rolls straight through all 3 towers
    var ballMat = PhysicallyBasedMaterial()
    ballMat.baseColor = .init(tint: .white)
    ballMat.roughness = .init(floatLiteral: 0.2)
    ballMat.metallic  = .init(floatLiteral: 0.8)

    let ball = ModelEntity(
        mesh: .generateSphere(radius: 0.45),
        materials: [ballMat]
    )
    // Center Z — cuts through the middle tower first, deflects into the others
    ball.position = [0, 0.45, 6]

    ball.components.set(CollisionComponent(
        shapes: [.generateSphere(radius: 0.45)]
    ))
    ball.components.set(PhysicsBodyComponent(
        shapes: [.generateSphere(radius: 0.45)],
        mass: 20.0,
        mode: .dynamic
    ))

    ball.applyLinearImpulse([0, 1, -150], relativeTo: nil)
    content.add(ball)
    entities.append(ball)

    return entities
}

// MARK: - Mode 4: Stress Test — Mini Cubes + Manual LOD

// Three towers of mini cubes — tests RealityKit's object limit on Apple Silicon.
// LOD runs in GameLoop every 10 frames: near cubes get full mesh,
// far cubes get a simplified mesh. This is the manual equivalent of
// what RealityKit.System will do automatically in V2.
//
// Cube count per tower: 8 cols × 8 rows × 3 depth = 192 cubes × 3 towers = 576 total
// M3 24GB target: stable 60fps with all physics active

// Pre-built meshes shared across all cubes — one MeshResource in GPU memory,
// N instances. Same as Unity's GPU instancing but explicit.
// Without this, 576 cubes = 576 separate GPU uploads = frame drop.
let stressMeshHD = MeshResource.generateBox(size: 0.18)
let stressMeshMD = MeshResource.generateBox(size: 0.16)
let stressMeshLD = MeshResource.generateBox(size: 0.12)

@MainActor
func setupTowerStress(
    in content: any RealityViewContentProtocol,
    audioResource: AudioFileResource?,
    onCubeCountChanged: @escaping (Int) -> Void,
    onCubesReady: @escaping ([ModelEntity]) -> Void
) -> [Entity] {

    var entities: [Entity]      = []
    var allCubes: [ModelEntity] = []

    let cubeSize: Float = 0.18
    let cols: Int = 6
    let rows: Int = 6
    let depth: Int = 6

    // Un solo bloque cúbico centrado — 8×8×8 = 512 cubos
    let towerZ: Float = 0.0

    for row in 0..<rows {
        for col in 0..<cols {
            for d in 0..<depth {

                let hue = CGFloat(row) / CGFloat(rows)
                var mat = PhysicallyBasedMaterial()
                mat.baseColor = .init(tint: .init(
                    hue: hue, saturation: 0.75, brightness: 0.9, alpha: 1.0
                ))

                let cube = ModelEntity(mesh: stressMeshHD, materials: [mat])

                let spacing: Float = cubeSize + 0.02
                let originX = -Float(cols) / 2.0 * spacing
                let originZ = towerZ - Float(depth) / 2.0 * spacing

                cube.position = [
                    originX + Float(col) * spacing,
                    cubeSize / 2 + Float(row) * spacing,
                    originZ + Float(d) * spacing
                ]

                cube.components.set(CollisionComponent(
                    shapes: [.generateBox(size: [cubeSize, cubeSize, cubeSize])]
                ))

                var physics = PhysicsBodyComponent(
                    shapes: [.generateBox(size: [cubeSize, cubeSize, cubeSize])],
                    mass: 0.2, mode: .dynamic  // ← estático hasta el impacto
                )
                physics.material = PhysicsMaterialResource.generate(
                    staticFriction: 0.6, dynamicFriction: 0.4, restitution: 0.05
                )
                cube.components.set(physics)
                
                content.add(cube)
                entities.append(cube)
                allCubes.append(cube)

            }
        }
    }

    onCubeCountChanged(allCubes.count)
    onCubesReady(allCubes)

    // Heavy ball — rolls through all 3 towers
    var ballMat = PhysicallyBasedMaterial()
    ballMat.baseColor = .init(tint: .init(white: 0.95, alpha: 1.0))
    ballMat.roughness = .init(floatLiteral: 0.1)
    ballMat.metallic  = .init(floatLiteral: 0.9)

    let ball = ModelEntity(mesh: .generateSphere(radius: 0.30), materials: [ballMat])
    ball.position = [-8, 0.55, 0]
    ball.components.set(CollisionComponent(shapes: [.generateSphere(radius: 0.55)]))
    ball.components.set(PhysicsBodyComponent(
        shapes: [.generateSphere(radius: 0.55)], mass: 50.0, mode: .dynamic
    ))
    ball.applyLinearImpulse([800, 1, 0], relativeTo: nil)
    content.add(ball)
    entities.append(ball)

    return entities
}

// LOD logic — called from GameLoop every 10 frames.
// Swaps mesh based on distance to camera. O(n) per call but cheap —
// MeshResource already lives on GPU, only the draw call reference changes.
@MainActor
func applyLOD(to cubes: [ModelEntity], listenerPosition: SIMD3<Float>) {
    for cube in cubes {
        let d = cube.position - listenerPosition
        let dist = sqrt(d.x*d.x + d.y*d.y + d.z*d.z)

        let targetMesh: MeshResource
        switch dist {
        case ..<4:   targetMesh = stressMeshHD
        case 4..<9:  targetMesh = stressMeshMD
        default:     targetMesh = stressMeshLD
        }

        // Only swap if different — avoids a ModelComponent write every frame
        if cube.model?.mesh !== targetMesh {
            cube.model?.mesh = targetMesh
        }
    }
}

