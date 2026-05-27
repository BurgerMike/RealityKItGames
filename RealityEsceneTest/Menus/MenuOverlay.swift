import SwiftUI

struct MenuOverlay: View {
    @Binding var currentMode:           SceneMode
    @Binding var isMenuOpen:            Bool
    let onVolver:                       () -> Void
    @Binding var currentDemoMode:       DemoMode
    @Binding var currentParticleMode:   ParticleMode
    let onDemoModeSelected:             ((DemoMode) -> Void)?
    let onParticleModeSelected:         ((ParticleMode) -> Void)?

    var body: some View {
        ZStack {
            Color.black.opacity(0.6)
                .ignoresSafeArea()

            VStack(spacing: 24) {

                // Title — nombre de la escena activa
                Text(currentMode.overlayTitle)
                    .font(.system(size: 28, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)

                // Submodos según escena
                VStack(spacing: 12) {
                    switch currentMode {
                    case .audioMovement:
                        // Sin submodos — solo info
                        InfoRow(text: "3 spheres moving on X, Y, Z axes")
                        InfoRow(text: "Use headphones for spatial audio")

                    case .fisica:
                        if let onSelect = onDemoModeSelected {
                            ForEach(DemoMode.allCases, id: \.self) { mode in
                                ModeButton(
                                    title:      mode.label,
                                    subtitle:   mode.hint,
                                    isSelected: currentDemoMode == mode
                                ) {
                                    onSelect(mode)
                                    isMenuOpen = false
                                }
                            }
                        }

                    case .particles:
                        if let onSelect = onParticleModeSelected {
                            ForEach(ParticleMode.allCases, id: \.self) { mode in
                                ModeButton(
                                    title:      mode.label,
                                    subtitle:   mode.hint,
                                    isSelected: currentParticleMode == mode
                                ) {
                                    onSelect(mode)
                                    isMenuOpen = false
                                }
                            }
                        }
                    }
                }

                Text("Press TAB to close")
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.gray)

                Button("← Main Menu") {
                    onVolver()
                }
                .font(.system(size: 13, design: .monospaced))
                .foregroundStyle(.red.opacity(0.8))
                .buttonStyle(.plain)
            }
            .padding(40)
            .background(.black.opacity(0.8))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }
}

// MARK: - InfoRow

struct InfoRow: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 13, design: .monospaced))
            .foregroundStyle(.white.opacity(0.6))
            .frame(width: 400, alignment: .leading)
            .padding(.horizontal, 16)
    }
}

// MARK: - ModeButton (sin cambios)

struct ModeButton: View {
    let title:      String
    let subtitle:   String
    let isSelected: Bool
    let action:     () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                    Text(subtitle)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.gray)
                }
                Spacer()
                if isSelected {
                    Text("ACTIVE")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.green)
                }
            }
            .padding(16)
            .background(isSelected ? Color.green.opacity(0.2) : Color.white.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.green : Color.white.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
        .frame(width: 400)
    }
}
