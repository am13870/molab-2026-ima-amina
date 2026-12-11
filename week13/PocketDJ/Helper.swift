//
//  Helper.swift
//  week11
//
//  Created by Amina Magomedova on 19.11.2026.
//
// based on the Helper from the class Voice Recorder sample code, week 06

import SwiftUI

// three kinds of sounds
let categories = ["Vehicles", "Machines", "Nature"]

// symbol for each category
func categoryIcon(_ category: String) -> String {
    switch category {
    case "Vehicles":
        return "car.fill"
    case "Machines":
        return "gearshape.2.fill"
    case "Nature":
        return "leaf.fill"
    default:
        // saving categories made by user, name+icon
        let saved = UserDefaults.standard.dictionary(forKey: "customIcons")
        // reading them as text pairs
        let customIcons = saved as? [String: String] ?? [:]
        // icon for the category or waveform if it was deleted but sample stayed
        return customIcons[category] ?? "waveform"
    }
}

// checking file creation time for sorting
func getFileDate(for file: URL) -> Date {
    let attributes = try! FileManager.default.attributesOfItem(atPath: file.path)
    return attributes[.creationDate] as! Date
}

// category from the file name
func sampleCategory(_ url: URL) -> String {
    let fileName = url.deletingPathExtension().lastPathComponent
    return String(fileName.split(separator: "_", maxSplits: 1)[0])
}

// name after the category
func displayName(_ url: URL) -> String {
    let fileName = url.deletingPathExtension().lastPathComponent
    return String(fileName.split(separator: "_", maxSplits: 1)[1])
}

// file name created using time
func timeName() -> String {
    let formatter = DateFormatter()
    formatter.dateFormat = "HH-mm-ss"
    return formatter.string(from: Date())
}

// formatting seconds into time text
func timeText(_ seconds: Int) -> String {
    return Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond))
}

// colours for each category
func categoryColor(_ category: String) -> Color {
    switch category {
    case "Vehicles":
        return Color("Denim")
    case "Machines":
        return Color("Yellow")
    case "Nature":
        return Color("Brown")
    default:
        return Color("Pink")
    }
}
