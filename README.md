# RealityEsceneTest

A macOS 3D interactive demo built entirely with native Apple frameworks — no third-party dependencies.

Explores the fundamentals of game development on macOS using RealityKit 4, spatial audio, physics simulation, and particle effects. Each scene is a self-contained technical demonstration with real-time HUD metrics.

> **V1 — Foundation.** V2 will introduce ECS Systems, Blender assets, and a proper Sleep System for physics optimization.

---

## Demo

https://www.youtube.com/watch?v=xN10R4W7R6o

---

## Scenes

### 🔊 Spatial Audio
Three spheres moving independently along X, Y, and Z axes.
Each sphere loops a different instrument — guitar, bass, synth.
`SpatialAudioComponent` + `AVAudioEnvironmentNode` apply HRTF automatically.
A compass HUD shows real-time sphere positions relative to the listener.

**Best experienced with:** AirPods Max or over-ear headphones.
AirPods Pro work but the spatial effect is more subtle due to driver size.

### 🎮 Physics
Four physics modes selectable via TAB overlay:

| Mode | Description |
|------|-------------|
| ⚽ Mass & Bounce | 3 balls — different mass, same drop height. Lighter ball bounces more. |
| 💥 Breakable Glass | Transparent sphere breaks on hard impact. Fragments spawn with random impulse. |
| 🏗 Tower Collapse | 3 towers in bowling pin formation. Ball rolls through and knocks them down. |
| ⚡ Stress Test — LOD | 216 physics cubes in a single block. Manual LOD swaps mesh every 10 frames based on camera distance. |

Audio volume scales with collision impulse on all modes — soft hit is quiet, hard hit is loud.

### ✨ Particles
Four particle effects using `ParticleEmitterComponent`:

| Effect | Key parameters |
|--------|----------------|
| 🌧 Rain | Plane emitter, high birthRate, gravity acceleration |
| ❄️ Snow | Low gravity, slow drift, round particles |
| 🔥 Fire | Sphere emitter, upward acceleration, orange→yellow color evolution + PointLight |
| ✨ Sparks | High velocity burst, white→orange fade |

---

## Architecture

```
App/
├── ContentView.swift          — scene routing via @State, no NavigationStack
├── RealityEsceneTestApp.swift

Camera/
├── CamaraController.swift     — @Observable, NSEvent monitors, WASD + mouse

Core/
├── GameLoop.swift             — CADisplayLink wrapper, adaptive frame rate
├── DisplayLinkView.swift      — NSViewRepresentable bridge for CADisplayLink
├── SystemMetrics.swift        — CPU usage via mach kernel

Menus/
├── MenuPrincipal.swift        — main menu, scene selection
├── MenuOverlay.swift          — in-scene TAB overlay, sub-mode selection

Scene/
├── BaseScene/
│   ├── BaseScene.swift        — shared floor, skybox, lighting, camera setup
│   └── SceneMode.swift        — scene enum

├── AudioMovement/
│   ├── AudioMovementScene.swift
│   ├── AudioSpheres.swift     — SpatialAudioComponent setup
│   └── SpatialHUD.swift       — compass + distance bars

├── Physics/
│   ├── PhysicsScene.swift
│   ├── PhysicsObjects.swift   — 4 demo modes + LOD logic

└── ParticleScene/
    ├── ParticleScene.swift
    └── ParticleEffects.swift  — 4 particle configurations

SoundArchives/
├── Guitarra.m4a, Bajo.m4a, Synth.m4a     — spatial audio spheres
└── BasketBall.m4a, BoxDrop.m4a, BrokenGlass.m4a — physics impacts
```

---

## Technical Highlights

**Adaptive frame rate**
`CADisplayLink` with `preferred: 0` — runs at the display's native rate (60Hz external, 120Hz ProMotion). No hardcoded target FPS.

**Manual LOD**
Stress Test swaps `MeshResource` every 10 frames based on distance to camera. Three shared mesh resources in GPU memory — HD, MD, LD. RealityKit 4 does not have automatic LOD; this is the manual equivalent of what `RealityKit.System` will handle in V2.

**Audio on collision**
`CollisionEvents.Began` subscription scales `SpatialAudioComponent.gain` with `event.impulse`. Same audio file, dynamic volume — no multiple audio assets needed.

**Glass break pattern**
On hard impact, the glass entity is removed and an invisible `Entity` takes its position to finish playing the break sound. Direct removal would cancel audio mid-play.

**Camera controller**
`@Observable` class with `NSEvent` local monitors. All monitors stored in `[Any]` array and removed on `stopListening()` — no memory leaks. `isPaused` clears all pressed keys via `didSet` to prevent stuck WASD/Shift on menu open.

---

## Stack

| Framework | Usage |
|-----------|-------|
| RealityKit 4 | Scene graph, entities, physics, particles, spatial audio |
| SwiftUI | All UI — no UIKit, no AppKit views |
| AVFoundation | `AudioFileResource`, `AVAudioEnvironmentNode` |
| AppKit | `NSEvent` monitors, `NSCursor`, `CADisplayLink` |
| Swift 6 | Strict concurrency throughout |

Zero third-party dependencies.

---

## Performance — Stress Test

Tested on MacBook Pro M3 24GB:

```
Before impact   →  CPU ~20%,  RAM ~200MB,  FPS 120
Peak impact     →  CPU ~100%, RAM ~1GB,    FPS 60+
Post simulation →  CPU ~50%,  RAM ~800MB,  FPS 60+
```

**Known behavior:** FPS drops after full cube explosion and does not recover to 120 until scene reload. Root cause: 216 dynamic physics bodies continue simulating even after settling. V2 will implement a `SleepSystem` via `RealityKit.System` that returns settled objects to `.static` mode.

⚠️ **Stress Test recommended minimum:** Apple Silicon M1, 8GB RAM.
Modify cube count at your own risk — 512+ objects will cause significant CPU and RAM usage.

---

## Requirements

- macOS 14.0+
- Xcode 16+
- Apple Silicon recommended

---

## Controls

| Input | Action |
|-------|--------|
| Mouse drag | Rotate camera |
| W A S D | Move camera |
| Shift + WASD | Run |
| TAB | Open scene menu |
| Click | Lock cursor to scene |
| Escape | Unlock cursor |

---

## Roadmap

```
V1 — Foundation (this repo)
     RealityKit primitives, physics, particles, spatial audio, manual LOD

V2 — ECS + Assets
     RealityKit.System — SleepSystem, LOD automation
     Blender assets via .usdz → Reality Composer Pro pipeline
     LEGO-style breakable towers — solid entity splits into fragments on impact
     Shared material instancing — reduce Fragment shader calls

V3 — Metal
     MTKView render loop
     Custom .metal shaders via CustomMaterial
     CPU/GPU workload separation
```

---

## Spanish / Español

Este proyecto está documentado en inglés para mayor alcance, pero fue desarrollado como parte de un proceso de aprendizaje de desarrollo nativo Apple — RealityKit, física, audio espacial y arquitectura Swift 6.

Si tienes preguntas en español, abre un issue.

---

## License

MIT — use freely, modify freely, no warranty of any kind.
If the Stress Test melts your Mac after you changed the cube count, that's on you. 😄

---

*Built with native Apple frameworks only. No Unity, no Unreal, no third-party SDKs.*

*By [BurgerMike](https://github.com/BurgerMike)*

