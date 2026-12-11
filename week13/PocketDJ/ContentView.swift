//
//  ContentView.swift
//  week11
//
//  Created by Amina Magomedova on 19.11.2026.
//

import SwiftUI


struct ContentView: View {
    // size of the background png in pixels
    let backgroundWidth: CGFloat = 1206
    let backgroundHeight: CGFloat = 2622
    let buttonWidth: CGFloat = 210

    var body: some View {
        NavigationStack {
            // checking the size of the screen
            GeometryReader { screen in
                // zoom scale
                let scale = max(screen.size.width / backgroundWidth, screen.size.height / backgroundHeight)

                // everything is centred
                ZStack {
                    // fills the screen, centred
                    Image("HomeBackground")
                        .resizable()
                        .scaledToFill()
                        .frame(width: screen.size.width, height: screen.size.height)
                        .clipped()

                    // record button
                    NavigationLink(destination: RecordView()) {
                        Image("RecordButton")
                            .resizable()
                            .scaledToFit()
                            .frame(width: buttonWidth * scale)
                    }
                    .buttonStyle(.plain)

                    // Library and Mixer at the bottom of the screen
                    VStack {
                        Spacer()
                        HStack(spacing: 92 * scale) {
                            NavigationLink(destination: LibraryView()) {
                                PillLabel(title: "Library", scale: scale)
                            }
                            NavigationLink(destination: MixerView()) {
                                PillLabel(title: "Mixer", scale: scale)
                            }
                        }
                        .buttonStyle(.plain)
                        .padding(.bottom, 195 * scale)
                    }
                }
            }
            // background goes under all other elements
            .ignoresSafeArea()
        }
    }
}

// custom button design (this UI will be used in the whole app for the final version)
struct PillLabel: View {
    var title: String
    var scale: CGFloat

    var body: some View {
        Text(title)
            // font settings
            .font(.custom("HelveticaNeue", fixedSize: 70 * scale))
            .foregroundStyle(.black)
            .frame(width: 470 * scale, height: 200 * scale)
            .background(Color("Sky"), in: Capsule())
            .overlay(Capsule().stroke(.black, lineWidth: 3 * scale))
    }
}

// pill button design
// custom buttons tyle from APple developer:
// https://developer.apple.com/documentation/swiftui/buttonstyle
struct PillButtonStyle: ButtonStyle {
    var color = Color("Sky")

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.black)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(color, in: Capsule())
            .overlay(Capsule().stroke(.black, lineWidth: 1.5))
            // smaller while pressed
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
    }
}

// round button style
struct CircleButtonStyle: ButtonStyle {
    var color = Color.white
    var size: CGFloat = 50

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: size * 0.4))
            .foregroundStyle(.black)
            .frame(width: size, height: size)
            .background(color, in: Circle())
            .overlay(Circle().stroke(.black, lineWidth: 1.5))
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
    }
}

#Preview {
    ContentView()
        .environment(AudioRecorder())
        .environment(MixEngine())
}
