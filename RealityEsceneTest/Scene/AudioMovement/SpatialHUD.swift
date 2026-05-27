// SpatialHUD.swift
// RealitySceneTest

import SwiftUI

private let sphereColors: [Color] = [.red, .green, .blue]
private let axisLabels: [String] = ["X  Left / Right", "Y  Vertical", "Z  Front / Back"]

struct SpatialHUD: View {
    let spherePositions:  [SIMD3<Float>]
    let listenerPosition: SIMD3<Float>
    let fps:              Double
    let cpu:              Double

    var body: some View {
        ZStack {
            VStack {
                HStack {
                    Spacer()
                    VStack(spacing: 2) {
                        Label("Spatial Audio Demo", systemImage: "headphones")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                        Text("Requires AirPods or Beats with Spatial Audio support")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.7))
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

                HStack(alignment: .bottom, spacing: 24) {

                    CompassView(
                        spherePositions: spherePositions,
                        listenerPosition: listenerPosition
                    )

                    VStack(alignment: .leading, spacing: 12) {
                        Text("DISTANCE")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(.gray)

                        ForEach(0..<3) { i in
                            if i < spherePositions.count {
                                let axisValue: Float = i == 0 ? spherePositions[i].x
                                                     : i == 1 ? spherePositions[i].y - 1.5
                                                     :          spherePositions[i].z
                                DistanceBar(
                                    label:    axisLabels[i],
                                    color:    sphereColors[i],
                                    position: axisValue,
                                    maxRange: 7.0
                                )
                            }
                        }
                    }
                    .padding(16)
                    .background(.black.opacity(0.7))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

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

// MARK: - CompassView

struct CompassView: View {
    let spherePositions:  [SIMD3<Float>]
    let listenerPosition: SIMD3<Float>

    private let size:  CGFloat = 120
    private let scale: CGFloat = 8

    var body: some View {
        ZStack {
            Circle()
                .fill(.black.opacity(0.7))
                .frame(width: size, height: size)

            ForEach([0.33, 0.66, 1.0], id: \.self) { ratio in
                Circle()
                    .stroke(.white.opacity(0.1), lineWidth: 1)
                    .frame(width: size * ratio, height: size * ratio)
            }

            Path { p in
                p.move(to:    CGPoint(x: size/2, y: 0))
                p.addLine(to: CGPoint(x: size/2, y: size))
            }
            .stroke(.white.opacity(0.15), lineWidth: 1)

            Path { p in
                p.move(to:    CGPoint(x: 0,    y: size/2))
                p.addLine(to: CGPoint(x: size, y: size/2))
            }
            .stroke(.white.opacity(0.15), lineWidth: 1)

            Text("L").font(.system(size: 9, design: .monospaced))
                .foregroundStyle(.white.opacity(0.4))
                .offset(x: -size/2 + 8, y: 0)
            Text("R").font(.system(size: 9, design: .monospaced))
                .foregroundStyle(.white.opacity(0.4))
                .offset(x: size/2 - 8, y: 0)
            Text("F").font(.system(size: 9, design: .monospaced))
                .foregroundStyle(.white.opacity(0.4))
                .offset(x: 0, y: -size/2 + 8)
            Text("B").font(.system(size: 9, design: .monospaced))
                .foregroundStyle(.white.opacity(0.4))
                .offset(x: 0, y: size/2 - 8)

            // Listener center dot
            Circle()
                .fill(.white)
                .frame(width: 8, height: 8)

            // Sphere dots — mapped from 3D world to 2D compass
            ForEach(0..<3) { i in
                if i < spherePositions.count {
                    let pos = worldToCompass(spherePositions[i])
                    Circle()
                        .fill(sphereColors[i])
                        .frame(width: 10, height: 10)
                        .shadow(color: sphereColors[i], radius: 4)
                        .offset(x: pos.x, y: pos.y)
                }
            }
        }
        .frame(width: size, height: size)
    }

    private func worldToCompass(_ pos: SIMD3<Float>) -> CGPoint {
        let relX = CGFloat(pos.x - listenerPosition.x)
        let relZ = CGFloat(pos.z - listenerPosition.z)
        let x = (relX / scale) * (size / 2)
        let y = (relZ / scale) * (size / 2)
        let maxR = size / 2 - 8
        let r = sqrt(x*x + y*y)
        if r > maxR {
            return CGPoint(x: x / r * maxR, y: y / r * maxR)
        }
        return CGPoint(x: x, y: y)
    }
}

// MARK: - DistanceBar

struct DistanceBar: View {
    let label:    String
    let color:    Color
    let position: Float
    let maxRange: Float

    private var ratio: CGFloat {
        CGFloat(max(-1.0, min(1.0, position / maxRange)))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(color)

            ZStack(alignment: .center) {
                // Track fondo
                RoundedRectangle(cornerRadius: 3)
                    .fill(.white.opacity(0.08))
                    .frame(width: 180, height: 6)

                // Línea central
                Rectangle()
                    .fill(.white.opacity(0.4))
                    .frame(width: 1, height: 10)

                // Fill direccional desde el centro
                GeometryReader { geo in
                    let center = geo.size.width / 2
                    let fill   = abs(ratio) * center
                    Rectangle()
                        .fill(color.opacity(0.8))
                        .frame(width: fill, height: 6)
                        .offset(x: ratio >= 0 ? center : center - fill)
                }
                .frame(width: 180, height: 6)
                .clipShape(RoundedRectangle(cornerRadius: 3))
            }
        }
    }
}

private func distance(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> Float {
    let d = a - b
    return sqrt(d.x*d.x + d.y*d.y + d.z*d.z)
}
