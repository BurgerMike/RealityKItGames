//
//  ContentView.swift
//  RealityEsceneTest
//
//  Created by Miguel Carlos Elizondo Martinez on 25/05/26.
//

import SwiftUI

struct ContentView: View {
    @State private var modoActivo: SceneMode? = nil

    var body: some View {
        if let modo = modoActivo {
            RealityScene(modoInicial: modo) {
                NSCursor.unhide()
                CGAssociateMouseAndMouseCursorPosition(1)
                modoActivo = nil
            }
        } else {
            MenuPrincipal { modo in
                modoActivo = modo
            }
        }
    }
}
