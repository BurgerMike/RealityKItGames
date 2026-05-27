// AudioMovementScene.swift
// RealitySceneTest
//
// Demonstrates 3D spatial audio using RealityKit + AVAudioEnvironmentNode.
// Each sphere moves along a single axis — the listener hears the sound
// shift direction in real time through headphones.
//
// Camera: mouse rotation only — no WASD.
// Movement of the spheres is the only variable, keeping the demo clean.

import SwiftUI
import RealityKit

struct AudioMovementScene: View {
    let controller: CameraController
    @Binding var isMenuOpen: Bool

    @State private var cameraAnchor = AnchorEntity(world: .zero)
    @State private var cameraEntity = PerspectiveCamera()
    @State private var gameLoop     = GameLoop()
    @State private var spheres:     [ModelEntity] = []
    @State private var bobTime:     Float = 0

    // Sphere world positions — read by SpatialHUD every frame
    // Updated in gameLoop.onFrame — NOT in RealityView update:
    // Writing @State inside update: causes "modifying state during view update"
    @State private var positions: [SIMD3<Float>] = Array(repeating: .zero, count: 3)

    @State private var currentFPS:      Double = 0
    @State private var cpuUsage:        Double = 0
    @State private var lastTimestamp:   Double = 0
    @State private var cpuFrameCounter: Int    = 0

    var body: some View {
        ZStack {
            RealityView { content in
                buildBaseScene(
                    in: content,
                    cameraAnchor: cameraAnchor,
                    cameraEntity: cameraEntity,
                    controller: controller
                )
                spheres = createAudioSpheres(in: content)
            } update: { _ in
                // Only move entities here — never write @State inside update:
                // RealityKit owns entity positions, SwiftUI owns @State
                guard spheres.count == 3 else { return }

                // Red   — X axis: horizontal circle left/right
                spheres[0].position = [sin(bobTime) * 7, 1.5, 0]

                // Green — Y axis: up and down, dephased by π/2
                spheres[1].position = [0, 1.5 + sin(bobTime * 0.8 - .pi/2) * 4, 0]

                // Blue  — Z axis: front/back, dephased by π
                spheres[2].position = [0, 1.5, sin(bobTime * 1.3 - .pi/3) * 7]
            }
            .onAppear {
                controller.position        = [0, 1.7, 0]
                controller.yaw             = 0
                controller.pitch           = 0
                controller.movementEnabled = false  // ← deshabilita WASD

                controller.startListening()
                setupCallbacks()

                gameLoop.onFrame = { timestamp in
                    guard !controller.isPaused else { return }

                    cameraAnchor.position    = controller.position
                    cameraAnchor.orientation = simd_quatf(angle: controller.yaw,   axis: [0, 1, 0])
                    cameraEntity.orientation = simd_quatf(angle: controller.pitch, axis: [1, 0, 0])

                    bobTime += 0.008

                    if spheres.count == 3 {
                        positions = spheres.map { $0.position }
                    }

                    if lastTimestamp > 0 {
                        currentFPS = 1.0 / (timestamp - lastTimestamp)
                    }
                    lastTimestamp = timestamp

                    cpuFrameCounter += 1
                    if cpuFrameCounter >= 60 {
                        cpuFrameCounter = 0
                        cpuUsage = getCPUUsage()
                    }
                }
            }
            .onDisappear {
                controller.movementEnabled = true  // ← restaura WASD para otras escenas
                gameLoop.stop()
                controller.stopListening()
                controller.resetKeys()
                for sphere in spheres { sphere.stopAllAudio() }
                spheres = []
                NSCursor.unhide()
                CGAssociateMouseAndMouseCursorPosition(1)
            }

            SpatialHUD(
                spherePositions:  positions,
                listenerPosition: controller.position,
                fps:              currentFPS,
                cpu:              cpuUsage
            )

            DisplayLinkView(gameLoop: gameLoop)
                .frame(width: 0, height: 0)
        }
    }

    private func setupCallbacks() {
        controller.onTabPressed = {
            Task { @MainActor in
                isMenuOpen.toggle()
                controller.isPaused = isMenuOpen
                if isMenuOpen {
                    NSCursor.unhide()
                    CGAssociateMouseAndMouseCursorPosition(1)
                } else {
                    NSCursor.hide()
                    CGAssociateMouseAndMouseCursorPosition(0)
                }
            }
        }
        controller.onEPressed = { }
    }
}

