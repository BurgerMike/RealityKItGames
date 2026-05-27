// AudioSpheres.swift
// RealitySceneTest
//
// Creates 3 spatial audio spheres, one per 3D axis.
// Each sphere loops its audio — RealityKit calculates
// distance and angle to the camera automatically.
// HRTF is applied by AVAudioEnvironmentNode with no extra code.

import RealityKit
import SwiftUI

// One source per axis — clearly separated so the listener
// can isolate each spatial direction independently
struct AudioSource {
    let file: String        // .m4a filename in the bundle
    let color: NSColor      // visual identifier
    let axis: String        // label shown in the HUD
}

@MainActor
func createAudioSpheres(in content: any RealityViewContentProtocol) -> [ModelEntity] {

    let sources: [AudioSource] = [
        AudioSource(file: "Guitarra", color: .red,   axis: "X — Left / Right"),
        AudioSource(file: "Bajo",     color: .green, axis: "Y — Up / Down"),
        AudioSource(file: "Synth",    color: .blue,  axis: "Z — Front / Back")
    ]

    // Starting positions — each sphere begins on its own axis
    // so the first second of audio already demonstrates direction
    let positions: [SIMD3<Float>] = [
        [ 3,  1.5,  -3],   // Red   — frente derecha
        [ 0,  3.0,  -3],   // Green — frente arriba
        [-3,  1.5,  -3]    // Blue  — frente izquierda
    ]

    var entities: [ModelEntity] = []

    for (index, source) in sources.enumerated() {
        guard let resource = try? AudioFileResource.load(
            named: "\(source.file).m4a",
            configuration: .init(shouldLoop: true)
        ) else {
            print("❌ Audio file not found: \(source.file).m4a")
            continue
        }

        // PhysicallyBasedMaterial — reflects light correctly
        // UnlitMaterial would look flat and unprofessional in video
        var material = PhysicallyBasedMaterial()
        material.baseColor = .init(tint: source.color)
        material.roughness = .init(floatLiteral: 0.2)
        material.metallic  = .init(floatLiteral: 0.8)

        let sphere = ModelEntity(
            mesh: .generateSphere(radius: 0.35),
            materials: [material]
        )
        sphere.position = positions[index]

        // distanceAttenuation .rolloff — volume drops naturally with distance
        // factor 2 = realistic falloff, not too aggressive for a small room
        var spatial = SpatialAudioComponent()
        spatial.gain = 0
        spatial.distanceAttenuation = .rolloff(factor: 2)
        sphere.components.set(spatial)
        sphere.playAudio(resource)

        content.add(sphere)
        entities.append(sphere)

        print("✅ Audio sphere loaded: \(source.file).m4a — \(source.axis)")
    }

    return entities
}
