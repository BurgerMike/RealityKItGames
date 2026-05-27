import SwiftUI

struct MenuPrincipal: View {
    let onStart: (SceneMode) -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 40) {
                Text("RealityScene")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundStyle(.white)

                VStack(spacing: 16) {
                    ModoButton("🔊 Audio Movement", modo: .audioMovement, onStart: onStart)
                    ModoButton("🎮 Física", modo: .fisica,  onStart: onStart)
                    ModoButton("✨ Particles", modo: .particles, onStart: onStart)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct ModoButton: View {
    let titulo: String
    let modo: SceneMode
    let onStart: (SceneMode) -> Void

    init(_ titulo: String, modo: SceneMode, onStart: @escaping (SceneMode) -> Void) {
        self.titulo = titulo
        self.modo = modo
        self.onStart = onStart
    }

    var body: some View {
        Button(titulo) { onStart(modo) }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
    }
}

