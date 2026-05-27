import SwiftUI
import RealityKit
import AppKit
import Observation

@Observable
final class CameraController {
    var position: SIMD3<Float> = [0, 1.7, 4]
    private let speed: Float = 0.05
    private var pressedKeys: Set<String> = []
    private let runSpeed: Float = 0.2
    // Guardamos TODOS los monitors — antes solo se guardaba el primero
    // y los otros 3 quedaban activos para siempre (memory leak)
    private var monitors: [Any] = []
    var yaw: Float = 0
    var pitch: Float = -.pi / 12
    var onTabPressed: (() -> Void)?
    var onEPressed: (() -> Void)?
    var movementEnabled: Bool = true

    // Al pausar — limpia todas las teclas inmediatamente
    // Sin esto, W o Shift quedan "atascadas" cuando el menú
    // roba el foco y keyUp nunca dispara para soltarlas
    var isPaused: Bool = false {
        didSet { if isPaused { pressedKeys.removeAll() } }
    }

    func startListening() {
        let keyDown = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            if event.keyCode == 53 {
                NSCursor.unhide()
                CGAssociateMouseAndMouseCursorPosition(1)
                return event
            }
            if event.keyCode == 48 {
                self.onTabPressed?()
                return nil
            }
            if event.charactersIgnoringModifiers == "e" {
                self.onEPressed?()
                return nil
            }
            self.pressedKeys.insert(event.charactersIgnoringModifiers ?? "")
            return nil
        }

        let keyUp = NSEvent.addLocalMonitorForEvents(matching: .keyUp) { [weak self] event in
            self?.pressedKeys.remove(event.charactersIgnoringModifiers ?? "")
            return event
        }

        let mouseMove = NSEvent.addLocalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            guard let self, !self.isPaused else { return event }
            self.handleMouseDelta(
                dx: Float(event.deltaX),
                dy: Float(event.deltaY)
            )
            return event
        }

        let mouseDown = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            guard let self, !self.isPaused else { return event }
            NSCursor.hide()
            CGAssociateMouseAndMouseCursorPosition(0)
            return event
        }

        let flags = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            if event.modifierFlags.contains(.shift) {
                self?.pressedKeys.insert("shift")
            } else {
                self?.pressedKeys.remove("shift")
            }
            return event
        }

        monitors = [keyDown, keyUp, mouseMove, mouseDown, flags].compactMap { $0 }
    }

    func stopListening() {
        monitors.forEach { NSEvent.removeMonitor($0) }
        monitors.removeAll()
    }

    func update() {
        guard movementEnabled else { return }
        var newPosition = position
        let currentSpeed = pressedKeys.contains("shift") ? runSpeed : speed
        let forward = SIMD3<Float>(-sin(yaw), 0, -cos(yaw))
        let right   = SIMD3<Float>( cos(yaw), 0, -sin(yaw))

        if pressedKeys.contains("w") { newPosition += forward * currentSpeed }
        if pressedKeys.contains("s") { newPosition -= forward * currentSpeed }
        if pressedKeys.contains("a") { newPosition -= right * currentSpeed }
        if pressedKeys.contains("d") { newPosition += right * currentSpeed }

        newPosition.x = max(-9.5, min(9.5, newPosition.x))
        newPosition.z = max(-9.5, min(9.5, newPosition.z))
        newPosition.y = 1.7
        position = newPosition
    }

    func handleMouseDelta(dx: Float, dy: Float) {
        let sensitivity: Float = 0.003
        yaw   -= dx * sensitivity
        pitch -= dy * sensitivity
        pitch = max(-.pi / 2, min(.pi / 2, pitch))
    }

    func resetKeys() {
        pressedKeys.removeAll()
    }
}

