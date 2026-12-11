//
//  LibraryView.swift
//  week11
//
//  Created by Amina Magomedova on 19.11.2026.
//
// based on the Voice Recorder sample code, week 06 (used in Music To Sleep app, RecordingsList - homework06)

import SwiftUI

// every saved sample filtered by category
struct LibraryView: View {
    @Environment(AudioRecorder.self) var recorder

    // which category is showing
    @State var shownCategory = "All"
    // pads using the renamed sample get a new file
    @Environment(MixEngine.self) var mixer
    // whether the pop-up is open
    @State var showRename = false
    // which sample
    @State var sampleToRename: URL? = nil
    // name being typed
    @State var newName = ""

    // samples that match the chosen filter
    var shownSamples: [Recording] {
        if shownCategory == "All" {
            return recorder.recordings
        }
        return recorder.recordings.filter { sampleCategory($0.fileURL) == shownCategory }
    }

    var body: some View {
        VStack(spacing: 0) {

            Text("Library")
                .font(.custom("HelveticaNeue", size: 34))
            .padding(.top, 10)

            // pill buttons for categories
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button("All") {
                        shownCategory = "All"
                    }
                    .buttonStyle(PillButtonStyle(color: shownCategory == "All" ? Color("Sky") : .white))

                    ForEach(recorder.allCategories, id: \.self) { category in
                        Button {
                            shownCategory = category
                        } label: {
                            Image(systemName: categoryIcon(category))
                        }
                        // chosen category button is filled with its own colour
                        .buttonStyle(PillButtonStyle(color: shownCategory == category ? categoryColor(category) : .white))
                    }
                }
                .padding()
            }

            // when there are no samples yet
            if shownSamples.isEmpty {
                Spacer()
                Text("No sounds here yet.\n Go out and record some!")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            else {
                List {
                    // one row per sample, fileURL to tell the rows apart
                    ForEach(shownSamples, id: \.fileURL) { sample in
                        SampleRow(audioURL: sample.fileURL)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                            // swipe from the left to rename, Apple developer swipe actions
                            // https://developer.apple.com/documentation/swiftui/view/swipeactions(edge:allowsfullswipe:content:)
                            .swipeActions(edge: .leading) {
                                Button("Rename", systemImage: "pencil") {
                                    sampleToRename = sample.fileURL
                                    // field starts with the current name
                                    newName = displayName(sample.fileURL)
                                    showRename = true
                                }
                                .tint(Color("Denim"))
                            }
                    }
                    // swiping to delete
                    .onDelete(perform: delete)
                }
                // plain list with its bg hidden so the grey page shows through
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        // grey page background
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color("Grey"))
        // pop-up with a text field for the new name
        .alert("Rename sample", isPresented: $showRename) {
            TextField("Sample name", text: $newName)
            Button("Cancel", role: .cancel) { }
            Button("Save") {
                renameSample()
            }
        }
    }

    // checking which file is at the row and deleting it
    func delete(at offsets: IndexSet) {
        var urlsToDelete = [URL]()
        for index in offsets {
            urlsToDelete.append(shownSamples[index].fileURL)
        }
        recorder.deleteRecording(urlsToDelete: urlsToDelete)
    }

    // renaming the sample
    func renameSample() {
        if let url = sampleToRename {
            // if there is already a sample with this name in this category
            let taken = recorder.recordings.contains {
                sampleCategory($0.fileURL) == sampleCategory(url) && displayName($0.fileURL) == newName
            }
            // renaming if it is not empty or contains a /
            if newName == "" || newName.contains("/") || taken {
                return
            }
            let newURL = recorder.renameRecording(url, to: newName)
            // a pad playing this sample switches to the new file
            mixer.updateSound(from: url, to: newURL)
        }
    }
}

// category icon, sample name, play/stop button
struct SampleRow: View {
    var audioURL: URL
    // each row gets its own player
    @State var audioPlayer = AudioPlayer()

    var body: some View {
        HStack(spacing: 14) {
            // category icon in a circle of its colour
            Image(systemName: categoryIcon(sampleCategory(audioURL)))
                .font(.system(size: 16))
                .frame(width: 40, height: 40)
                .background(categoryColor(sampleCategory(audioURL)), in: Circle())
                .overlay(Circle().stroke(.black, lineWidth: 1.5))
            // sample name
            Text(displayName(audioURL))
            Spacer()
            // play or stop depending on the current state
            Button(action: {
                if audioPlayer.isPlaying {
                    audioPlayer.stopPlayback()
                }
                else {
                    audioPlayer.startPlayback(audio: audioURL)
                }
            }) {
                // changing the icon accordingly
                Image(systemName: audioPlayer.isPlaying ? "stop.fill" : "play.fill")
            }
            .buttonStyle(CircleButtonStyle(color: Color("Green"), size: 40))
        }
        .foregroundStyle(.black)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.white, in: Capsule())
        .overlay(Capsule().stroke(.black, lineWidth: 1.5))
    }
}

#Preview {
    LibraryView()
        .environment(AudioRecorder())
        .environment(MixEngine())
}
