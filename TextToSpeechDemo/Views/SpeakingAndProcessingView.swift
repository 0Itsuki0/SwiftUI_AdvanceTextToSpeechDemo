//
//  SpeakingAndProcessingView.swift
//  TextToSpeechDemo
//
//  Created by Itsuki on 2025/09/28.
//

import SwiftUI
import AVFAudio

struct SpeakingAndProcessingView: View {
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
        @Bindable var manager = manager
        
        List {
            
            Section("Recording") {
                
                VStack(spacing: 16) {
                    HStack(spacing: 16) {
                        Text("Record Speech To File")
                        
                        Spacer()
                        
                        Button(action: {
                            if manager.isRecording {
                                manager.stopRecording()
                            } else {
                                do {
                                    try manager.startRecording()
                                } catch(let error) {
                                    manager.error = error
                                }
                            }
                        }, label: {
                            Text(manager.isRecording ? "Finish" : "Start")
                        })
                    }
                    
                   
                    if manager.preProcessDestinationURL.fileExists, !manager.isRecording {
                        HStack(spacing: 16) {
                            VStack(alignment: .leading) {
                                Text("Pre-Processed")
                                Text("- Without Effects Applied")
                                    .font(.subheadline)
                            }
                            .foregroundStyle(.secondary)
                            
                            Spacer()
                            ShareLink(item: manager.preProcessDestinationURL, label: {
                                Image(systemName: "square.and.arrow.up")
                                    .contentShape(Circle())
                            })
                        }
                    }

                    
                    if manager.postProcessDestinationURL.fileExists, !manager.isRecording {
                        HStack(spacing: 16) {
                            VStack(alignment: .leading) {
                                Text("Post-Processed")
                                Text("- After Effects Applied")
                                    .font(.subheadline)
                            }
                            .foregroundStyle(.secondary)
                            
                            Spacer()
                            ShareLink(item: manager.postProcessDestinationURL, label: {
                                Image(systemName: "square.and.arrow.up")
                                    .contentShape(Circle())
                            })
                        }
                        
                    }
                }
                .buttonStyle(.borderless)
                
            }
            
            Section("Effects Applied") {
                HStack {
                    Text("Delay Time (sec)")
                        .lineLimit(1)
                        .layoutPriority(1)

                    Spacer()
                    
                    TextField("", value: $manager.delayTime, format: .number.precision(.fractionLength(1)))
                        .keyboardType(.decimalPad)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                }
                
                VStack(alignment: .leading, spacing: 24) {
                    HStack(spacing: 16) {
                        Text("Reverb Wet Dry Mix (%)")

                        Spacer()
                        
                        Slider(value: $manager.wetDryMix, in: 0...100.0)
                        Text(String(format: "%.2f", manager.wetDryMix))
                            .foregroundStyle(.secondary)

                    }
                }
            }

            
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
                withEffect: true, inputMode: $inputMode,
                text: $text,
                immediate: $immediate,
                voice: $voice,
                rate: $rate,
                pitchMultiplier: $pitchMultiplier,
                volume: $volume,
                preUtteranceDelay: $preUtteranceDelay,
                postUtteranceDelay: $postUtteranceDelay
            )
            
            
            if let powerLevels = manager.playerOutput {
                Section("Player Output") {
                    PowerMetricsView(powerLevels: powerLevels)
                }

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
        .navigationTitle("Speak, Record, Mix")
        .navigationBarTitleDisplayMode(.large)
        .onDisappear {
            self.manager.stopRecording()
            self.manager.stopSpeaking(true)
        }
        .onAppear {
            self.manager.removeExistingAudioFiles()
        }

    }
}
