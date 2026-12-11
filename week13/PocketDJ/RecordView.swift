//
//  RecordView.swift
//  week11
//
//  Created by Amina Magomedova on 19.11.2026.
//

import SwiftUI
import Combine

struct RecordView: View {
    @Environment(AudioRecorder.self) var recorder

    @State var typedName = ""
    @State var chosenCategory = "Vehicles"
    @State var seconds = 0
    @State var savedNote: String? = nil
    @State var showNewCategory = false
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        // category tiles size depending on the number
        let tileHeight: CGFloat = recorder.allCategories.count > 3 ? 90 : 130
        // every category plus the 'Add yours' tile at the end
        let tileCount = recorder.allCategories.count + 1
        // 2 tiles per row, adding 1 before dividing rounds up
        let rowCount = (tileCount + 1) / 2

        VStack(spacing: 0) {

            Text("Record")
                .font(.custom("HelveticaNeue", size: 34))
                .padding(.top, 10)

            // rows in a VStack, 2 tiles per row in an HStack
            VStack(spacing: 12) {
                ForEach(0..<rowCount, id: \.self) { row in
                    HStack(spacing: 12) {
                        ForEach(0..<2, id: \.self) { column in
                            // tile number counting along each row
                            let index = row * 2 + column
                            // category tile for numbers that have a category
                            if index < recorder.allCategories.count {
                                let category = recorder.allCategories[index]
                                CategoryTile(category: category,
                                             isChosen: chosenCategory == category,
                                             height: tileHeight)
                                // tapping to choose this category for the next recording
                                    .onTapGesture {
                                        // the category can't be changed during the recording
                                        if recorder.recording == false {
                                            chosenCategory = category
                                        }
                                    }
                                // press and hold to open menu, from Apple's contextMenu modifier
                                // https://developer.apple.com/documentation/swiftui/view/contextmenu(menuitems:)
                                    .contextMenu {
                                        // only categories added by user can be removed
                                        if categories.contains(category) == false {
                                            Button("Remove category", systemImage: "trash", role: .destructive) {
                                                recorder.removeCategory(category)
                                                // going back to a built-in category
                                                chosenCategory = "Vehicles"
                                            }
                                        }
                                    }
                            }
                            // 'Add yours' tile after the last category
                            else if index == recorder.allCategories.count {
                                // the tile right after the last category makes a new one
                                Button {
                                    showNewCategory = true
                                }
                                label: {
                                    VStack(spacing: 8) {
                                        Image(systemName: "plus")
                                            .font(.system(size: 34))
                                        Text("Add yours")
                                    }
                                    .frame(maxWidth: .infinity)
                                    .frame(height: tileHeight)
                                    .foregroundStyle(.black)
                                    // dashed black outline
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .strokeBorder(.black, style: StrokeStyle(lineWidth: 1.5, dash: [8]))
                                    )
                                }
                                .buttonStyle(.plain)
                                .disabled(recorder.recording)
                            }
                            else {
                                // empty space so a tile on the last row stays half wide
                                Color.clear
                                    .frame(maxWidth: .infinity)
                                    .frame(height: tileHeight)
                            }
                        }
                    }
                }
            }
            .padding(.top, 24)

            // field to add recording name
            TextField("Sample name...", text: $typedName)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(.white, in: Capsule())
                .overlay(Capsule().stroke(.black, lineWidth: 1.5))
                .padding(.top, 24)

            Spacer()

            // monospacedDigit keeps the numbers the same width
            Text(timeText(seconds))
                .font(.custom("HelveticaNeue", size: 50))
                .monospacedDigit()
                .foregroundStyle(recorder.recording ? Color("Red") : Color.black)

            // starting and stopping the recording button
            Button(action: recordStopAction) {
                ZStack {
                    Circle()
                        .fill(Color("Red"))
                    Circle()
                        .stroke(.black, lineWidth: 2)
                    // switching betweenr ecord and stop buttons
                    if recorder.recording {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(.white)
                            .stroke(.black, lineWidth: 2)
                            .frame(width: 40, height: 40)
                    }
                    else {
                        Circle()
                            .fill(.white)
                            .stroke(.black, lineWidth: 2)
                            .frame(width: 44, height: 44)
                    }
                }
                .frame(width: 110, height: 110)
            }
            .buttonStyle(.plain)
            .padding(.top, 12)
            .padding(.bottom, 30)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color("Grey"))
        .overlay(alignment: .top) {
            // added after user testing - confirming that the sample was saved
            if let note = savedNote {
                // note, tick icon, and text
                Label(note, systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.black)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(.white, in: Capsule())
                    .overlay(Capsule().stroke(.black, lineWidth: 1.5))
                    .padding(.top, 8)
                    // slides down from the top and fades in
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        // runs by itself every second
        .onReceive(timer) { _ in
            // only counts while recording
            if recorder.recording {
                seconds += 1
            }
        }
        // 'Add yours' sheet opend when adding new category
        .sheet(isPresented: $showNewCategory) {
            // after saving this new category is chosen
            NewCategorySheet { name in
                chosenCategory = name
            }
            .environment(recorder)
        }
    }
    // starting or stopping the recording
    func recordStopAction() {
        if recorder.recording {
            // stop and get back the name the sample was saved under
            let savedName = recorder.stopRecording()
            // clear the name field and clock for the next sound
            typedName = ""
            seconds = 0
            // show the saved note
            withAnimation {
                savedNote = "\"\(savedName)\" saved"
            }
            // hide it again after 2 seconds - scheduled execution, learned from Apple Developer
            // https://developer.apple.com/documentation/dispatch/dispatchqueue/asyncafter(deadline:execute:)
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                withAnimation {
                    savedNote = nil
                }
            }
        }
        // start a new recording with the chosen name and category
        else {
            recorder.startRecording(name: typedName, category: chosenCategory)
        }
    }
}
// one category tile
struct CategoryTile: View {
    var category: String
    var isChosen: Bool
    var height: CGFloat

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: categoryIcon(category))
                .font(.system(size: 38))
            Text(category)
            // long names stay on one line
                .lineLimit(1)
        }
        .foregroundStyle(.black)
        // fill the width of its column
        .frame(maxWidth: .infinity)
        .frame(height: height)
        // chosen tile is filled with its category colour, others are white
        .background(isChosen ? categoryColor(category) : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        // black outline, thicker on the chosen tile
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(.black, lineWidth: isChosen ? 3 : 1.5)
        )
    }
}
// 'Add yours' sheet
struct NewCategorySheet: View {
    @Environment(AudioRecorder.self) var recorder
    // closing the sheet - dismiss action
    // https://developer.apple.com/documentation/swiftui/environmentvalues/dismiss
    @Environment(\.dismiss) var dismiss
    // run after saving with the new name
    var onSave: (String) -> Void
    // name and icon highlighted
    @State var name = ""
    @State var chosenIcon = "bird.fill"
    // icons for custom categories
    let icons = [
        "bird.fill", "dog.fill", "wind", "drop.fill",
        "bell.fill", "music.note", "person.2.fill", "cup.and.saucer.fill",
        "hammer.fill", "bicycle", "airplane", "ferry.fill",
        "tram.fill", "building.2.fill", "door.left.hand.open", "bolt.fill"
    ]

    var body: some View {
        // title bar
        NavigationStack {
            VStack(spacing: 24) {
                // category name field
                TextField("Category name", text: $name)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(.white, in: Capsule())
                    .overlay(Capsule().stroke(.black, lineWidth: 1.5))

                // 4 rows of 4 icons
                VStack(spacing: 12) {
                    // 4 icons in each row
                    ForEach(0..<4, id: \.self) { row in
                        HStack(spacing: 12) {
                            ForEach(0..<4, id: \.self) { column in
                                let icon = icons[row * 4 + column]
                                Image(systemName: icon)
                                    .font(.system(size: 26))
                                    .foregroundStyle(.black)
                                    .frame(width: 60, height: 60)
                                    // chosen icon is pink others are white
                                    .background(chosenIcon == icon ? Color("Pink") : Color.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                    // black outline thicker on the chosen icon
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .stroke(.black, lineWidth: chosenIcon == icon ? 3 : 1.5)
                                    )
                                    // tap to choose the icon
                                    .onTapGesture {
                                        chosenIcon = icon
                                    }
                            }
                        }
                    }
                }

                Spacer()
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color("Grey"))
            .navigationTitle("New category")
            // buttons in the title bar, toolbar placement
            // https://developer.apple.com/documentation/swiftui/toolbaritemplacement
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // close the sheet without saving
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                // saving - storing the category and choosing it
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        recorder.addCategory(name: name, icon: chosenIcon)
                        onSave(name)
                        dismiss()
                    }
                    // _ or / break the file names
                    .disabled(name == "" || name.contains("_") || name.contains("/"))
                }
            }
        }
    }
}

#Preview {
    RecordView()
        .environment(AudioRecorder())
}
