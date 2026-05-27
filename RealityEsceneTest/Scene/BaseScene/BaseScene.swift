// BaseScene.swift
// RealitySceneTest
//
// Shared base for all scenes — floor, walls, camera, and lighting.
// Every scene calls buildBaseScene() as its first step.
//
// Lighting setup:
// DirectionalLight — main light, creates shadows
// PointLight       — fill light, removes harsh shadows on spheres

import SwiftUI
import RealityKit

@MainActor
func buildBaseScene(
    in content: any RealityViewContentProtocol,
    cameraAnchor: AnchorEntity,
    cameraEntity: PerspectiveCamera,
    controller: CameraController
) {
    // Floor — dark material so spheres stand out in video
    let floor = ModelEntity(
        mesh: .generatePlane(width: 20, depth: 20),
        materials: [SimpleMaterial(color: .init(white: 0.5, alpha: 1), isMetallic: false)]
    )
    floor.components.set(CollisionComponent(
        shapes: [.generateBox(width: 30, height: 0.01, depth: 30)]
    ))
    floor.components.set(PhysicsBodyComponent(
        shapes: [.generateBox(width: 30, height: 0.01, depth: 30)],
        mass: 0,
        mode: .static
    ))
    content.add(floor)

    // Reemplaza todas las paredes en BaseScene.swift
    // Una esfera gigante que rodea la escena — skybox simple

    let skyMat = SimpleMaterial(
        color: .init(white: 0.25, alpha: 1),  // ← de 0.12 a 0.25
        isMetallic: false
    )

    let skybox = ModelEntity(
        mesh: .generateSphere(radius: 15),
        materials: [skyMat]
    )
    // isDoubleSided — la esfera se ve desde adentro
    skybox.scale = .init(x: -1, y: 1, z: 1)  // invierte normales para ver desde dentro
    content.add(skybox)

    // Main light — directional, creates depth and shadows
    // Without this everything looks flat — no sense of 3D space
    let mainLight = PointLight()
    mainLight.light.color     = .init(red: 1.0, green: 0.95, blue: 0.9, alpha: 1.0)
    mainLight.light.intensity = 8000
    mainLight.light.attenuationRadius = 25
    mainLight.position = [0, 8, 0]
    content.add(mainLight)

    // Fill light — soft blue, lifts shadows on the spheres
    // Gives the scene a subtle studio look
    let fillLight = PointLight()
    fillLight.light.color = .init(red: 0.4, green: 0.6, blue: 1.0, alpha: 1.0)
    fillLight.light.intensity = 800
    fillLight.light.attenuationRadius = 20
    fillLight.position  = [0, 4, 0]
    content.add(fillLight)

    // Camera
    cameraEntity.camera.fieldOfViewInDegrees = 75
    cameraEntity.orientation = simd_quatf(angle: 0, axis: [1, 0, 0])
    cameraAnchor.name  = "cameraAnchor"
    cameraAnchor.position = controller.position
    cameraAnchor.addChild(cameraEntity)
    content.add(cameraAnchor)
}
