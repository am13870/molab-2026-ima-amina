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
    @State var mixer = MixEngine()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(recorder)
                .environment(mixer)
                .font(.custom("HelveticaNeue", size: 17))
                .tint(.black)
            // a palette of my specific colours in assets
                .preferredColorScheme(.light)
        }
    }
}


