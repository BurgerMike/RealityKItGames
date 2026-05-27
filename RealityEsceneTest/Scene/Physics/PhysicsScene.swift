// PhysicsScene.swift
// RealitySceneTest
//
// Physics demo with 4 modes — TAB opens overlay to select mode.
// Each mode cleans up its entities before the next one loads.

import SwiftUI
import RealityKit

struct PhysicsScene: View {
    let controller: CameraController
    @Binding var isMenuOpen:      Bool
    @Binding var currentDemoMode: DemoMode

    @State private var cameraAnchor    = AnchorEntity(world: .zero)
    @State private var cameraEntity    = PerspectiveCamera()
    @State private var gameLoop        = GameLoop()
    @State private var activeEntities: [Entity] = []

    @State private var basketballAudio:  AudioFileResource? = nil
    @State private var boxDropAudio:     AudioFileResource? = nil
    @State private var brokenGlassAudio: AudioFileResource? = nil

    @State private var sceneContent: (any RealityViewContentProtocol)? = nil

    // Stress test state — cubes array lives here so GameLoop can run LOD on them
    @State private var stressCubes:     [ModelEntity] = []
    @State private var stressCubeCount: Int           = 0
    @State private var lodFrameCounter: Int           = 0

    @State private var currentFPS:      Double = 0
    @State private var cpuUsage:        Double = 0
    @State private var lastTimestamp:   Double = 0
    @State private var cpuFrameCounter: Int    = 0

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

                basketballAudio  = try? await AudioFileResource(
                    named: "BasketBall.m4a",
                    configuration: .init(shouldLoop: false)
                )
                boxDropAudio     = try? await AudioFileResource(
                    named: "BoxDrop.m4a",
                    configuration: .init(shouldLoop: false)
                )
                brokenGlassAudio = try? await AudioFileResource(
                    named: "BrokenGlass.m4a",
                    configuration: .init(shouldLoop: false)
                )

                loadMode(currentDemoMode, in: content)
            }
            .onChange(of: currentDemoMode) { _, newMode in
                guard let content = sceneContent else { return }
                loadMode(newMode, in: content)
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

                    // LOD — only runs in stress mode, every 10 frames
                    if currentDemoMode == .towerStress && !stressCubes.isEmpty {
                        lodFrameCounter += 1
                        if lodFrameCounter >= 10 {
                            lodFrameCounter = 0
                            applyLOD(to: stressCubes, listenerPosition: controller.position)
                        }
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

            PhysicsHUD(
                mode:      currentDemoMode,
                fps:       currentFPS,
                cpu:       cpuUsage,
                cubeCount: currentDemoMode == .towerStress ? stressCubeCount : nil
            )

            DisplayLinkView(gameLoop: gameLoop)
                .frame(width: 0, height: 0)
        }
    }

    // MARK: - Mode Loading

    private func loadMode(_ mode: DemoMode, in content: any RealityViewContentProtocol) {
        activeEntities.forEach { $0.removeFromParent() }
        activeEntities  = []
        stressCubes     = []
        stressCubeCount = 0
        lodFrameCounter = 0

        switch mode {
        case .balls:
            activeEntities = setupBalls(in: content, audioResource: basketballAudio)
        case .breakable:
            activeEntities = setupBreakable(
                in: content,
                softResource:      basketballAudio,
                breakResource:     brokenGlassAudio,
                onFragmentCreated: { frag in activeEntities.append(frag) }
            )
        case .tower:
            activeEntities = setupTower(in: content, audioResource: boxDropAudio)
        case .towerStress:
            activeEntities = setupTowerStress(
                in: content,
                audioResource:      boxDropAudio,
                onCubeCountChanged: { count in stressCubeCount = count },
                onCubesReady:       { cubes in stressCubes     = cubes }
            )
        }
    }

    // MARK: - Callbacks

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

// MARK: - PhysicsHUD

struct PhysicsHUD: View {
    let mode:      DemoMode
    let fps:       Double
    let cpu:       Double
    var cubeCount: Int? = nil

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
                    Text("[ TAB ]  change mode")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.gray)
                        .padding(10)
                        .background(.black.opacity(0.6))
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        if let count = cubeCount {
                            // Shows total physics objects — the point of the stress test
                            Text("OBJ  \(count)")
                                .foregroundStyle(.yellow)
                        }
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

