//
//  SpeechEntryView.swift
//  TextToSpeechDemo
//
//  Created by Itsuki on 2025/09/28.
//


import SwiftUI

struct SpeechEntryView: View {
    @Binding var inputMode: TextInputMode
    @Binding var text: String

    var body: some View {
        Section {
            VStack(spacing: 16) {
                Picker(selection: $inputMode, content: {
                    Text("String")
                        .tag(TextInputMode.string)
                    Text("SSML")
                        .tag(TextInputMode.ssml)
                }, label: { })
                .labelsHidden()
                .pickerStyle(.segmented)
                
                TextEditor(text: $text)
                    .onChange(of: inputMode, initial: true, {
                        if inputMode == .string {
                            self.text = "I love Pikachu! I love Pikachu! I love Pikachu! I love Pikachu!"
                        } else {
                            
                            let ssml = """
                            <speak>
                                <prosody volume="soft">I love </prosody>
                                <break time="1s" />
                                <prosody rate="200%" volume="loud">Pikachu!</prosody>
                            </speak>
                            """.trimmingCharacters(in: .whitespacesAndNewlines)

                            self.text = ssml
                        }
                    })
                    .padding(.all, 8)
                    .font(.system(size: 16))
                    .lineHeight(.multiple(factor: 1.5))
                    .foregroundStyle(.secondary)
                    .frame(minHeight: 48)
            }
        }

    }
}
