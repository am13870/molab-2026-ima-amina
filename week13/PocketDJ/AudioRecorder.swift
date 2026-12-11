//
//  AudioRecorder.swift
//  week11
//
//  Created by Amina Magomedova on 19.11.2026.
//
// based on Audio Recorder from the class Voice Recorder sample code, week 06

import Foundation
import SwiftUI
import AVFoundation

// recording samples and keeping them in a list
@Observable
class AudioRecorder {
    init() {
        // load what was saved before
        fetchRecording()
    }

    var audioRecorder: AVAudioRecorder!
    var recordings = [Recording]()
    var recording = false

    // categories added by user
    var customIcons = UserDefaults.standard.dictionary(forKey: "customIcons") as? [String: String] ?? [:]

    // default categories first, then added
    var allCategories: [String] {
        return categories + customIcons.keys.sorted()
    }

    // save a new category and its icon
        func addCategory(name: String, icon: String) {
            if categories.contains(name) == false {
                customIcons[name] = icon
                UserDefaults.standard.set(customIcons, forKey: "customIcons")
            }
        }

    // removing a category the user made
    func removeCategory(_ name: String) {
        customIcons[name] = nil
        UserDefaults.standard.set(customIcons, forKey: "customIcons")
    }

    // record and save the file as "category_name.m4a"
    func startRecording(name: String, category: String) {
        let recordingSession = AVAudioSession.sharedInstance()
        do {
            // letting the app use the mic
            try recordingSession.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try recordingSession.setActive(true)
        }
        
        catch {
            print("Failed to record")
        }

        // if no name was entered then time is used to name the file
        var sampleName = name
        if sampleName == "" {
            sampleName = timeName()
        }

        // folder with app's files
        let documentPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        // file name includes both category and name
        let audioFilename = documentPath.appendingPathComponent("\(category)_\(sampleName).m4a")

        // recording settings
        let settings = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        do {
            audioRecorder = try AVAudioRecorder(url: audioFilename, settings: settings)
            audioRecorder.record()
            recording = true
        }
        
        catch {
            print("Failed to record")
        }
    }

    // stop recording and give back the sample name for the 'saved' note
    func stopRecording() -> String {
        audioRecorder.stop()
        recording = false
        fetchRecording()
        // recorder remembers which file it was writing to
        return displayName(audioRecorder.url)
    }
    // read the folder and rebuild the list of samples
    func fetchRecording() {
        recordings.removeAll()
        let fileManager = FileManager.default
        let documentDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let directoryContents = try! fileManager.contentsOfDirectory(at: documentDirectory, includingPropertiesForKeys: nil)

        for audio in directoryContents {
            // only sound files, skipping the songs folder used by mixer
            if audio.pathExtension == "m4a" {
                let recording = Recording(fileURL: audio, createdAt: getFileDate(for: audio))
                recordings.append(recording)
            }
        }
        // newest first
        recordings.sort(by: { $0.createdAt.compare($1.createdAt) == .orderedDescending })
    }

    // delete by swiping
    func deleteRecording(urlsToDelete: [URL]) {
        for url in urlsToDelete {
            do {
                try FileManager.default.removeItem(at: url)
            }
            
            catch {
                print("File could not be deleted")
            }
        }
        fetchRecording()
    }
    
    // renaming the sample - added after in-class demonstration suggestions
    // file renaming logic taken from Apple developer forum:
    // https://developer.apple.com/forums/thread/88695
    func renameRecording(_ url: URL, to newName: String) -> URL {
        // keeping the category and only changing the name
        let folder = url.deletingLastPathComponent()
        let newURL = folder.appendingPathComponent("\(sampleCategory(url))_\(newName).m4a")
        // if renaming fails because of duplicate name, unwanted symbols
        do {
            try FileManager.default.moveItem(at: url, to: newURL)
        }
        catch {
            print("File could not be renamed")
        }
        // refreshing to see the new name
        fetchRecording()
        return newURL
    }
}
