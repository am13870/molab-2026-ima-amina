//
//  Helper.swift
//  week11
//
//  Created by Amina Magomedova on 19.11.2026.
//

import Foundation

// four kinds of city sounds
let categories = ["Traffic", "Transit", "Buildings", "Machines"]

// symbol for each category
func categoryIcon(_ category: String) -> String {
    switch category {
    case "Traffic":
        return "car.fill"
    case "Transit":
        return "tram.fill"
    case "Buildings":
        return "building.2.fill"
    default:
        return "gearshape.2.fill"
    }
}

// checking file creation time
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

// formatting seconds into clock text
func timeText(_ seconds: Int) -> String {
    return Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond))
}
