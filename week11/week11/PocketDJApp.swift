//
//  PocketDJApp.swift
//  week11
//
//  Created by Amina Magomedova on 19.11.2026.
//

import SwiftUI

@main
struct PocketDJApp: App {
    @State var recorder = AudioRecorder()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(recorder)
        }
    }
}


