//
//  BasicSpeakingView.swift
//  TextToSpeechDemo
//
//  Created by Itsuki on 2025/09/28.
//

import SwiftUI
import AVFAudio


struct BasicSpeakingView: View {
    @Environment(TextToSpeechManager.self) private var manager
        
    @State private var text: String = ""
    @State private var showSpeechSettings: Bool = false
    
    @State private var inputMode: TextInputMode = .string
    @State private var immediate: Bool = false
    @State private var voice: AVSpeechSynthesisVoice? = nil
    @State private var rate: Float = AVSpeechUtteranceDefaultSpeechRate
    @State private var pitchMultiplier: Float = 1.0
    @State private var volume: Float = 1.0
    @State private var preUtteranceDelay: TimeInterval = 0.0
    @State private var postUtteranceDelay: TimeInterval = 0.0

    var body: some View {
        List {
            SpeechSettingsView(
                inputMode: $inputMode,
                immediate: $immediate,
                voice: $voice,
                rate: $rate,
                pitchMultiplier: $pitchMultiplier,
                volume: $volume,
                preUtteranceDelay: $preUtteranceDelay,
                postUtteranceDelay: $postUtteranceDelay
            )
            
            SpeechEntryView(inputMode: $inputMode, text: $text)

            StartSpeakingButtonView(
                withEffect: false, inputMode: $inputMode,
                text: $text,
                immediate: $immediate,
                voice: $voice,
                rate: $rate,
                pitchMultiplier: $pitchMultiplier,
                volume: $volume,
                preUtteranceDelay: $preUtteranceDelay,
                postUtteranceDelay: $postUtteranceDelay
            )
            
            
            if !manager.utterances.isEmpty {
                Section {
                    ForEach(manager.utterances) { utterance in
                        Text(utterance.displayString)
                    }
                }
                .listSectionMargins(.bottom, 8)

                Section {
                    HStack(spacing: 16) {
                        Button(action: {
                            if manager.speakerState == .paused {
                                do {
                                    try self.manager.resumeSpeaking()
                                } catch(let error) {
                                    self.manager.error = error
                                }
                            } else {
                                self.manager.pauseSpeaking(true)
                            }
                        }, label: {
                            Text(manager.speakerState == .paused ? "Resume" : "Pause")
                                .padding(.horizontal, 8)
                        })
                        .buttonStyle(.borderedProminent)
                        
                        Button(action: {
                            manager.stopSpeaking(true)
                        }, label: {
                            Text("Cancel")
                                .padding(.horizontal, 8)
                        })
                        .buttonStyle(.borderedProminent)
                        .tint(.red.mix(with: .black, by: 0.05))

                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .listRowBackground(Color.clear)
                }
                .listSectionMargins(.top, 0)
                
            }
   
        }
        .navigationTitle("Basic Speaking")
        .navigationBarTitleDisplayMode(.large)
        .onDisappear {
            self.manager.stopSpeaking(true)
        }

    }
}
