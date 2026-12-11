//
//  MixEngine.swift
//  week11
//
//  Created by Amina Magomedova on 27.11.2026.
//

import Foundation
import SwiftUI
import AVFoundation

// sound and settings of one pad
struct Pad {
    var soundURL: URL? = nil
    var volume: Float = 0.8
    // from slower and deeper to faster and higher
    var speed: Float = 1
    // clean to full radio sound
    var radio: Float = 0
    // 0 - dry, 100 - full reverb
    var reverb: Float = 0
    var isPlaying = false
}

// playing looping sounds, arranging them into a song, saving saves it as a file
// one chain per clip joining one mixer, based on Apple developer clip launcher sample
// https://developer.apple.com/documentation/avfaudio/building-an-audio-sequencer-to-arrange-and-play-clips
// Apple developer AVAEMixerSample (looping sounds through effects)
// https://developer-mdn.apple.com/library/archive/samplecode/AVAEMixerSample/Listings/README_md.html
@Observable
class MixEngine {

    let padCount = 9
    // every song has 4 equal parts
    let partCount = 4

    // any pad change is sent straight to the audio parts
    var pads = [Pad]() {
        didSet { applyAllSettings() }
    }
    var selectedPad = 0

    // 30, 60, 120 sec
    var songLength = 60 {
        // saved file is out of date
        didSet {
            exportedSong = nil
        }
    }
    // true when the pad plays in that part
    var parts = [[Bool]]() {
        didSet {
            exportedSong = nil
        }
    }
    var isSongPlaying = false
    // seconds since the song started
    var songTime = 0.0
    var currentPart = 0
    var exportedSong: URL? = nil
    // length of one part
    var partLength: Double {
        return Double(songLength) / Double(partCount)
    }

    // item 0 in every array belongs to pad 0
    // AVAudioEngine: https://developer.apple.com/documentation/avfaudio/avaudioengine
    let engine = AVAudioEngine()
    var players = [AVAudioPlayerNode]()
    var speedUnits = [AVAudioUnitVarispeed]()
    var radioUnits = [AVAudioUnitDistortion]()
    var reverbUnits = [AVAudioUnitReverb]()
    // each pad's sound is kept in memory so it starts instantly
    var buffers = [AVAudioPCMBuffer?]()

    // recordings' format set in AudioRecorder
    let soundFormat = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!

    init() {
        for _ in 0..<padCount {
            let player = AVAudioPlayerNode()
            // speed, slower is also deeper
            // https://developer.apple.com/documentation/avfaudio/avaudiounitvarispeed
            let speed = AVAudioUnitVarispeed()
            // Apple's distortion with the ready-made radio tower preset
            // https://developer.apple.com/documentation/avfaudio/avaudiounitdistortion
            let radio = AVAudioUnitDistortion()
            radio.loadFactoryPreset(.speechRadioTower)
            // a big room effect
            // https://developer.apple.com/documentation/avfaudio/performing-offline-audio-processing
            let reverb = AVAudioUnitReverb()
            reverb.loadFactoryPreset(.largeHall)

            engine.attach(player)
            engine.attach(speed)
            engine.attach(radio)
            engine.attach(reverb)
            engine.connect(player, to: speed, format: soundFormat)
            engine.connect(speed, to: radio, format: soundFormat)
            engine.connect(radio, to: reverb, format: soundFormat)
            engine.connect(reverb, to: engine.mainMixerNode, format: soundFormat)

            players.append(player)
            speedUnits.append(speed)
            radioUnits.append(radio)
            reverbUnits.append(reverb)
            buffers.append(nil)
            pads.append(Pad())
            parts.append([false, false, false, false])
        }
        applyAllSettings()
    }

    // start on appear, stop on disappear, from AudioKit Cookbook drum pads
    // https://github.com/AudioKit/Cookbook/blob/main/Cookbook/CookbookCommon/Sources/CookbookCommon/Recipes/MiniApps/Drums.swift
    func start() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            try engine.start()
        } catch {
            print("Could not start the mixer")
        }
    }
    func stop() {
        stopSong()
        engine.stop()
    }

    // reads a recording into memory and puts it on a pad
    func loadSound(_ url: URL, into index: Int) {
        stopPad(index)
        do {
            let file = try AVAudioFile(forReading: url)
            // an empty buffer as long as the file, then fill it
            let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat,
                                          frameCapacity: AVAudioFrameCount(file.length))!
            try file.read(into: buffer)
            buffers[index] = buffer
            pads[index].soundURL = url
        }
        catch {
            print("Could not load the sound")
        }
    }

    // empties a pad and takes it out of the song
    func clearPad(_ index: Int) {
        stopPad(index)
        buffers[index] = nil
        pads[index] = Pad()
        parts[index] = [false, false, false, false]
    }
    
    // use the new file address for renamed samples
    func updateSound(from oldURL: URL, to newURL: URL) {
        for index in 0..<padCount {
            if pads[index].soundURL == oldURL {
                pads[index].soundURL = newURL
            }
        }
    }
    
    // starts a pad looping, scheduleBuffer and .loops from Apple developer https://developer.apple.com/documentation/avfaudio/avaudioplayernode
    func startPad(_ index: Int) {
        // empty pad
        guard let buffer = buffers[index]
        else {
            return
        }
        // clear anything left
        players[index].stop()
        players[index].scheduleBuffer(buffer, at: nil, options: .loops)
        players[index].play()
        pads[index].isPlaying = true
    }

    // pads tab, only one sound plays at a time
    func previewPad(_ index: Int) {
        stopAll()
        startPad(index)
    }

    func stopPad(_ index: Int) {
        players[index].stop()
        pads[index].isPlaying = false
    }

    func stopAll() {
        for index in 0..<padCount {
            stopPad(index)
        }
    }
    // play or stop the song
    func playSong() {
        stopAll()
        songTime = 0
        currentPart = 0
        isSongPlaying = true
        startPart(0)
    }

    func stopSong() {
        isSongPlaying = false
        songTime = 0
        stopAll()
    }
    // moving the clock and switching pads when a new part begins
    func songTick() {
        if isSongPlaying == false {
            return
        }
        songTime += 0.1
        // end of the song
        if songTime >= Double(songLength) {
            stopSong()
            return
        }
        let part = Int(songTime / partLength)
        if part != currentPart {
            currentPart = part
            startPart(part)
        }
    }

    // playing the pads that are on in this part, stopping the rest
    func startPart(_ part: Int) {
        for index in 0..<padCount {
            if parts[index][part] {
                if pads[index].isPlaying == false {
                    startPad(index)
                }
            }
            else {
                stopPad(index)
            }
        }
    }

    // tapping a cell on the song tab
    func toggleCell(_ index: Int, _ part: Int) {
        parts[index][part].toggle()
        // a change in the part playing now is heard
        if isSongPlaying && part == currentPart {
            startPart(part)
        }
    }

    // wand button - start with one sound, add layers
    func buildUp() {
        let shapes = [
            // first sound: the whole song
            [true, true, true, true],
            // second - from part 2
            [false, true, true, true],
            // third: parts 2 and 3
            [false, true, true, false],
            // fourth and later - only the peak
            [false, false, true, false]
        ]
        var filledCount = 0
        for index in 0..<padCount {
            if pads[index].soundURL != nil {
                parts[index] = shapes[min(filledCount, 3)]
                filledCount += 1
            }
        }
    }

    // eraser button
    func clearSong() {
        for index in 0..<padCount {
            parts[index] = [false, false, false, false]
        }
    }

    // plays the song fast and silently through the engine and writes it to a file
    // offline manual rendering from "Performing offline audio processing"
    // https://developer.apple.com/documentation/avfaudio/performing-offline-audio-processing
    func exportSong() {
        stopSong()
        engine.stop()
        do {
            // switch the engine from the speaker to handing over sound
            let format = engine.mainMixerNode.outputFormat(forBus: 0)
            try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)
            try engine.start()

            // songs get their own folder separate from the sample library
            let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let folder = documents.appendingPathComponent("Songs")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let songURL = folder.appendingPathComponent("Pocket DJ \(timeName()).m4a")

            // m4a file matching the engine's sample
            let settings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: format.sampleRate,
                AVNumberOfChannelsKey: format.channelCount
            ]
            let file = try AVAudioFile(forWriting: songURL, settings: settings,
                                       commonFormat: .pcmFormatFloat32, interleaved: false)
            let buffer = AVAudioPCMBuffer(pcmFormat: engine.manualRenderingFormat,
                                          frameCapacity: engine.manualRenderingMaximumFrameCount)!

            // switching the right pads on and rendering that part
            for part in 0..<partCount {
                startPart(part)
                var framesLeft = AVAudioFrameCount(partLength * format.sampleRate)
                while framesLeft > 0 {
                    let frames = min(framesLeft, buffer.frameCapacity)
                    try engine.renderOffline(frames, to: buffer)
                    try file.write(from: buffer)
                    framesLeft -= frames
                }
            }
            exportedSong = songURL
        }
        catch {
            print("Could not save the song")
        }
        // playing through the speaker
        stopAll()
        engine.stop()
        engine.disableManualRenderingMode()
        start()
    }

    func applyAllSettings() {
        for index in 0..<pads.count {
            applySettings(index)
        }
    }

    func applySettings(_ index: Int) {
        let pad = pads[index]
        players[index].volume = pad.volume
        // rate 1 - normal speed
        speedUnits[index].rate = pad.speed
        // distortion wetDryMix controlled by a slider, clean sound vs only the effect
        // https://developer.apple.com/documentation/avfaudio/avaudiounitdistortion/wetdrymix
        radioUnits[index].wetDryMix = pad.radio
        // same setting as the AudioKit Cookbook's reverb
        // https://github.com/AudioKit/Cookbook/blob/main/Cookbook/CookbookCommon/Sources/CookbookCommon/Recipes/Reverbs/Reverb.swift
        reverbUnits[index].wetDryMix = pad.reverb
    }
}
