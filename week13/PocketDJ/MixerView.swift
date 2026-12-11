//
//  MixerView.swift
//  week11
//
//  Created by Amina Magomedova on 27.11.2026.
//

import SwiftUI
import Combine

struct MixerView: View {
    @Environment(MixEngine.self) var mixer
    @Environment(AudioRecorder.self) var recorder

    @State var tab = "Pads"
    // sample sheet filling the empty pad
    @State var showLibrary = false
    @State var padToFill = 0

    // the song clock
    let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 16) {

            HStack(spacing: 8) {
                ForEach(["Pads", "Song"], id: \.self) { option in
                    Button {
                        tab = option
                    } label: {
                        Text(option)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PillButtonStyle(color: tab == option ? Color("Sky") : .white))
                }
            }
            .pickerStyle(.segmented)

            if tab == "Pads" {
                PadSettings()

                // grid of the drum pads (3 rows of 3 pads) from the AudioKit Cookbook
                // https://github.com/AudioKit/Cookbook/blob/main/Cookbook/CookbookCommon/Sources/CookbookCommon/Recipes/MiniApps/Drums.swift
                VStack(spacing: 10) {
                    ForEach(0..<3, id: \.self) { row in
                        HStack(spacing: 10) {
                            ForEach(0..<3, id: \.self) { column in
                                // pad number counting along each row
                                let index = row * 3 + column
                                PadView(pad: mixer.pads[index], isSelected: index == mixer.selectedPad)
                                    .onTapGesture {
                                        padTapped(index)
                                    }
                                    // press and hold a filled pad to clear it, from Apple's contextMenu modifier
                                    // https://developer.apple.com/documentation/swiftui/view/contextmenu(menuitems:)
                                    .contextMenu {
                                        if mixer.pads[index].soundURL != nil {
                                            Button("Clear pad", systemImage: "trash", role: .destructive) {
                                                mixer.clearPad(index)
                                            }
                                        }
                                    }
                            }
                        }
                    }
                }

                Spacer()
            }
            else {
                SongView()
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color("Grey"))
        // start the engine when the page opens, stop it when it closes (AudioKit Cookbook drum pads)
        .onAppear { mixer.start() }
        .onDisappear { mixer.stop() }
        // switching tabs silences everything so pads do not overlap playing
        .onChange(of: tab) {
            mixer.stopSong()
        }
        .onReceive(timer) { _ in
            mixer.songTick()
        }
        // the 'Add samples' sheet - Apple's sheet modifier:
        // https://developer.apple.com/documentation/swiftui/view/sheet(ispresented:ondismiss:content:)
        .sheet(isPresented: $showLibrary) {
            SoundPicker(padIndex: padToFill)
        }
    }

    // empty pad opens the sample sheet, filled pad is selected and played
    func padTapped(_ index: Int) {
        if mixer.pads[index].soundURL == nil {
            padToFill = index
            showLibrary = true
        }
        else {
            mixer.selectedPad = index
            mixer.previewPad(index)
        }
    }
}

// filled and empty pad design
struct PadView: View {
    var pad: Pad
    var isSelected: Bool

    // outline colour for pads
    var outlineColor: Color {
            if pad.soundURL == nil {
                return .clear
            }
            return .black
        }
    // outline thickness for when the pad is playing or selected
    var outlineWidth: CGFloat {
            if pad.isPlaying {
                return 5
            }
            if isSelected {
                return 3
            }
            return 1.5
        }
    
    var body: some View {
        ZStack {
            if let url = pad.soundURL {
                let category = sampleCategory(url)
                // filled with the category colour
                RoundedRectangle(cornerRadius: 16)
                    .fill(categoryColor(category))
                VStack(spacing: 4) {
                    Image(systemName: categoryIcon(category))
                        .font(.system(size: 30))
                    Text(displayName(url))
                        .font(.custom("HelveticaNeue", size: 12))
                        .lineLimit(1)
                }
                .foregroundStyle(.black)
                .padding(4)
            }
            else {
                // empty pad, dashed outline with a +
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(.black, style: StrokeStyle(lineWidth: 1.5, dash: [6]))
                Image(systemName: "plus")
                    .font(.title2)
                    .foregroundStyle(.black)
            }
        }
        // always a square
        .aspectRatio(1, contentMode: .fit)
        // selected pad with an outline
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(outlineColor, lineWidth: outlineWidth)
        )
        // the whole square responds to tap
        .contentShape(Rectangle())
    }
}

// settings for the selected pad
struct PadSettings: View {
    @Environment(MixEngine.self) var mixer

    var body: some View {
        // sliders write into mixer pads
        @Bindable var mixer = mixer
        let index = mixer.selectedPad

        if let url = mixer.pads[index].soundURL {
            VStack(spacing: 14) {
                HStack {
                    // category icon in a circle of its colour
                    Image(systemName: categoryIcon(sampleCategory(url)))
                        .font(.system(size: 18))
                        .foregroundStyle(.black)
                        .frame(width: 40, height: 40)
                        .background(categoryColor(sampleCategory(url)), in: Circle())
                        .overlay(Circle().stroke(.black, lineWidth: 1.5))
                    Text(displayName(url))
                        .font(.custom("HelveticaNeue", size: 20))
                        .bold()
                    Spacer()
                    // play or pause depending on whether the pad is playing
                    Button {
                        if mixer.pads[index].isPlaying {
                            mixer.stopPad(index)
                        }
                        else {
                            mixer.previewPad(index)
                        }
                    }
                    // changing symbol on the button
                    label: {
                        Image(systemName: mixer.pads[index].isPlaying ? "pause.fill" : "play.fill")
                    }
                    .buttonStyle(CircleButtonStyle(color: Color("Green"), size: 44))
                }

                // sliders for each effect
                HStack(spacing: 20) {
                    VStack(spacing: 10) {
                        SettingSlider(name: "Volume", value: $mixer.pads[index].volume, range: 0...1, step: 0.05)
                        SettingSlider(name: "Radio", value: $mixer.pads[index].radio, range: 0...100, step: 5)
                    }
                    VStack(spacing: 10) {
                        SettingSlider(name: "Speed", value: $mixer.pads[index].speed, range: 0.5...2, step: 0.1)
                        SettingSlider(name: "Reverb", value: $mixer.pads[index].reverb, range: 0...100, step: 5)
                    }
                }
            }
        }
        else {
            // placeholder symbol when nothing is selected
            Image(systemName: "square.grid.3x3.fill")
                .font(.system(size: 50))
                .foregroundStyle(.tertiary)
                .frame(height: 120)
        }
    }
}

// label with a slider under
struct SettingSlider: View {
    var name: String
    @Binding var value: Float
    var range: ClosedRange<Float>
    var step: Float

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name)
                .font(.custom("HelveticaNeue", size: 13))
                .foregroundStyle(.secondary)
            Slider(value: $value, in: range, step: step)
        }
    }
}

// song tab, pads are arranged in 4 parts, like the clip grid in AVFAudio - sample code
// https://developer.apple.com/documentation/avfaudio/building-an-audio-sequencer-to-arrange-and-play-clips
struct SongView: View {
    @Environment(MixEngine.self) var mixer

    var body: some View {
        @Bindable var mixer = mixer

        VStack(spacing: 12) {

            // song length as pills
            HStack(spacing: 8) {
                ForEach([30, 60, 120], id: \.self) { length in
                    Button {
                        mixer.songLength = length
                    } label: {
                        Text(timeText(length))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PillButtonStyle(color: mixer.songLength == length ? Color("Sky") : .white))
                }
            }
            // song length can't be changed while playing
            .disabled(mixer.isSongPlaying)

            // the start time of each part
            HStack(spacing: 6) {
                // empty space above the icons so the times line up with the cells
                Color.clear
                    .frame(width: 40, height: 1)
                ForEach(0..<mixer.partCount, id: \.self) { part in
                    Text(timeText(Int(Double(part) * mixer.partLength)))
                        .font(.custom("HelveticaNeue", size: 12))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.top, 8)

            // one row for every filled pad
            ForEach(0..<mixer.padCount, id: \.self) { index in
                if let url = mixer.pads[index].soundURL {
                    SongRow(index: index, category: sampleCategory(url))
                }
            }

            HStack(spacing: 16) {
                // fill in the preset shape
                Button(action: mixer.buildUp) {
                    Image(systemName: "wand.and.stars")
                }
                // switch every cell off
                Button(action: mixer.clearSong) {
                    Image(systemName: "eraser")
                }
            }
            // white circles with a black outline
            .buttonStyle(CircleButtonStyle())
            .padding(.top, 8)

            Spacer()

            HStack {
                // how far into the song we are
                Text(timeText(Int(mixer.songTime)))
                    .font(.custom("HelveticaNeue", size: 20))
                    .monospacedDigit()
                    .frame(width: 70, alignment: .leading)

                Spacer()

                Button {
                    if mixer.isSongPlaying {
                        mixer.stopSong()
                    }
                    else {
                        mixer.playSong()
                    }
                }
                label: {
                    ZStack {
                        Circle()
                            .stroke(Color.black.opacity(0.15), lineWidth: 5)
                        // draws only part of the circle, fills as the song plays - Apple's trim:
                        // https://developer.apple.com/documentation/swiftui/shape/trim(from:to:)
                        Circle()
                            .trim(from: 0, to: mixer.songTime / Double(mixer.songLength))
                            .stroke(Color.black, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        // the red button inside the ring
                        Circle()
                            .fill(Color("Red"))
                            .stroke(.black, lineWidth: 1.5)
                            .padding(9)
                        Image(systemName: mixer.isSongPlaying ? "stop.fill" : "play.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(.black)
                    }
                    .frame(width: 90, height: 90)
                }
                .buttonStyle(.plain)

                Spacer()

                // save first, then share the file
                Group {
                    if let song = mixer.exportedSong {
                        // opens the iPhone share sheet - Apple's ShareLink:
                        // https://developer.apple.com/documentation/swiftui/sharelink
                        ShareLink(item: song) {
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                    else {
                        Button(action: mixer.exportSong) {
                            Image(systemName: "square.and.arrow.down")
                        }
                        .disabled(mixer.isSongPlaying)
                    }
                }
                // white circle with a black outline for both save and share
                .buttonStyle(CircleButtonStyle())
                // both buttons get the same spot on the right
                .frame(width: 70, alignment: .trailing)
            }
            .padding(.bottom, 10)
        }
    }
}

// row of the song - pad icon, a cell for each part
struct SongRow: View {
    @Environment(MixEngine.self) var mixer
    var index: Int
    var category: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: categoryIcon(category))
                .font(.title3)
                .foregroundStyle(.black)
                .frame(width: 40, height: 40)
                .background(categoryColor(category))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(.black, lineWidth: 1.5))

            ForEach(0..<mixer.partCount, id: \.self) { part in
                // lit cell - this pad plays in this part
                let isOn = mixer.parts[index][part]
                // current part of the song has an outline
                let isNow = mixer.isSongPlaying && part == mixer.currentPart

                RoundedRectangle(cornerRadius: 8)
                    // lit cells in the category colour
                    .fill(isOn ? categoryColor(category) : Color.white)
                    .frame(height: 40)
                    // black outline thicker on the playing tab
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(.black, lineWidth: isNow ? 4 : 1.5)
                    )
                    .onTapGesture {
                        mixer.toggleCell(index, part)
                    }
            }
        }
    }
}

// sheet for filling an empty pad
struct SoundPicker: View {
    @Environment(AudioRecorder.self) var recorder
    @Environment(MixEngine.self) var mixer
    // closing the sheet - Apple's dismiss action:
    // https://developer.apple.com/documentation/swiftui/environmentvalues/dismiss
    @Environment(\.dismiss) var dismiss
    var padIndex: Int

    // only unused samples can be added to avoid duplicates
    var unusedSamples: [Recording] {
        recorder.recordings.filter { sample in
            mixer.pads.contains { $0.soundURL == sample.fileURL } == false
        }
    }

    var body: some View {
        NavigationStack {
            List(unusedSamples, id: \.fileURL) { sample in
                Button {
                    mixer.loadSound(sample.fileURL, into: padIndex)
                    mixer.selectedPad = padIndex
                    dismiss()
                }
                label: {
                    HStack(spacing: 14) {
                        // category icon in a circle of its colour
                        Image(systemName: categoryIcon(sampleCategory(sample.fileURL)))
                            .font(.system(size: 16))
                            .frame(width: 36, height: 36)
                            .background(categoryColor(sampleCategory(sample.fileURL)), in: Circle())
                            .overlay(Circle().stroke(.black, lineWidth: 1.5))
                        Text(displayName(sample.fileURL))
                        Spacer()
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.white, in: Capsule())
                    .overlay(Capsule().stroke(.black, lineWidth: 1.5))
                }
                .buttonStyle(.plain)
                // no list box or lines between rows
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
            // the grey page shows through the list
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color("Grey"))
            .navigationTitle("Add samples")
            .navigationBarTitleDisplayMode(.inline)
        }
        // opens at half height, can be pulled up to full - Apple developer, presentationDetents:
        // https://developer.apple.com/documentation/swiftui/view/presentationdetents(_:)
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    MixerView()
        .environment(MixEngine())
        .environment(AudioRecorder())
}
