// ParticleScene.swift
// RealitySceneTest
//
// Particle effects demo — TAB opens overlay to select effect.
// Each effect is a self-contained Entity cleaned up on mode change.

import SwiftUI
import RealityKit

struct ParticleScene: View {
    let controller: CameraController
    @Binding var isMenuOpen:          Bool
    @Binding var currentParticleMode: ParticleMode

    @State private var cameraAnchor   = AnchorEntity(world: .zero)
    @State private var cameraEntity   = PerspectiveCamera()
    @State private var gameLoop       = GameLoop()
    @State private var activeEntities: [Entity] = []
    @State private var sceneContent:  (any RealityViewContentProtocol)? = nil

    @State private var currentFPS:    Double = 0
    @State private var cpuUsage:      Double = 0
    @State private var lastTimestamp:  Double = 0
    @State private var cpuFrameCounter: Int   = 0

    var body: some View {
        ZStack {
            RealityView { content in
                sceneContent = content
                buildBaseScene(
                    in: content,
                    cameraAnchor: cameraAnchor,
                    cameraEntity: cameraEntity,
                    controller: controller
                )
                loadEffect(currentParticleMode, in: content)
            }
            .onChange(of: currentParticleMode) { _, newMode in
                guard let content = sceneContent else { return }
                loadEffect(newMode, in: content)
            }
            .onAppear {
                controller.startListening()
                setupCallbacks()

                gameLoop.onFrame = { timestamp in
                    guard !controller.isPaused else { return }
                    controller.update()
                    cameraAnchor.position    = controller.position
                    cameraAnchor.orientation = simd_quatf(angle: controller.yaw,   axis: [0, 1, 0])
                    cameraEntity.orientation = simd_quatf(angle: controller.pitch, axis: [1, 0, 0])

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
                gameLoop.stop()
                controller.stopListening()
                controller.resetKeys()
                activeEntities.forEach { $0.removeFromParent() }
                activeEntities = []
                NSCursor.unhide()
                CGAssociateMouseAndMouseCursorPosition(1)
            }

            ParticleHUD(
                mode: currentParticleMode,
                fps:  currentFPS,
                cpu:  cpuUsage
            )

            DisplayLinkView(gameLoop: gameLoop)
                .frame(width: 0, height: 0)
        }
    }

    private func loadEffect(_ mode: ParticleMode, in content: any RealityViewContentProtocol) {
        activeEntities.forEach { $0.removeFromParent() }
        activeEntities = []

        switch mode {
        case .rain:   activeEntities = setupRain(in: content)
        case .snow:   activeEntities = setupSnow(in: content)
        case .fire:   activeEntities = setupFire(in: content)
        case .sparks: activeEntities = setupSparks(in: content)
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
    }
}

// MARK: - ParticleHUD

struct ParticleHUD: View {
    let mode: ParticleMode
    let fps:  Double
    let cpu:  Double

    var body: some View {
        ZStack {
            VStack {
                HStack {
                    Spacer()
                    VStack(spacing: 2) {
                        Text(mode.label)
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                        Text(mode.hint)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.black.opacity(0.7))
                    .clipShape(Capsule())
                    Spacer()
                }
                .padding(.top, 20)

                Spacer()

                HStack(alignment: .bottom) {
                    Text("[ TAB ]  change effect")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.gray)
                        .padding(10)
                        .background(.black.opacity(0.6))
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text("FPS  \(String(format: "%.0f", fps))")
                        Text("CPU  \(String(format: "%.1f", cpu))%")
                    }
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.green)
                    .padding(12)
                    .background(.black.opacity(0.7))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .padding(20)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

