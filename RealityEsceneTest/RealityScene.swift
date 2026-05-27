import SwiftUI
import RealityKit

struct RealityScene: View {
    let modoInicial: SceneMode
    let onVolver:    () -> Void

    @State private var currentMode:         SceneMode
    @State private var isMenuOpen =         false
    @State private var controller =         CameraController()

    // Submodos — owned here so MenuOverlay can read and write them
    @State private var currentDemoMode:     DemoMode     = .balls
    @State private var currentParticleMode: ParticleMode = .rain

    init(modoInicial: SceneMode, onVolver: @escaping () -> Void) {
        self.modoInicial = modoInicial
        self.onVolver    = onVolver
        _currentMode     = State(initialValue: modoInicial)
    }

    var body: some View {
        ZStack {
            switch currentMode {
            case .audioMovement:
                AudioMovementScene(
                    controller: controller,
                    isMenuOpen: $isMenuOpen
                )
            case .fisica:
                PhysicsScene(
                    controller:      controller,
                    isMenuOpen:      $isMenuOpen,
                    currentDemoMode: $currentDemoMode
                )
            case .particles:
                ParticleScene(
                    controller:          controller,
                    isMenuOpen:          $isMenuOpen,
                    currentParticleMode: $currentParticleMode
                )
            }

            if isMenuOpen {
                MenuOverlay(
                    currentMode:            $currentMode,
                    isMenuOpen:             $isMenuOpen,
                    onVolver:               onVolver,
                    currentDemoMode:        $currentDemoMode,
                    currentParticleMode:    $currentParticleMode,
                    onDemoModeSelected: { mode in
                        currentDemoMode = mode
                        isMenuOpen      = false
                        controller.isPaused = false
                        NSCursor.hide()
                        CGAssociateMouseAndMouseCursorPosition(0)
                        // También carga el modo en FisicaScene via binding
                    },
                    onParticleModeSelected: { mode in
                        currentParticleMode = mode
                        isMenuOpen          = false
                        controller.isPaused = false
                        NSCursor.hide()
                        CGAssociateMouseAndMouseCursorPosition(0)
                    }
                )
            }
        }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
