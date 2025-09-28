//
//  SpeechSettingsView.swift
//  TextToSpeechDemo
//
//  Created by Itsuki on 2025/09/28.
//


import SwiftUI
import AVFAudio


struct SpeechSettingsView: View {
    @Environment(TextToSpeechManager.self) private var manager

    @Binding var inputMode: TextInputMode

    @Binding var immediate: Bool
    @Binding var voice: AVSpeechSynthesisVoice?
    @Binding var rate: Float
    @Binding var pitchMultiplier: Float
    @Binding var volume: Float
    @Binding var preUtteranceDelay: TimeInterval
    @Binding var postUtteranceDelay: TimeInterval

    @State private var showSpeechSettings: Bool = false

    var body: some View {
        Section {
            
            VoicePicker(voice: $voice)
                .environment(self.manager)
            

            if self.showSpeechSettings {

                HStack(spacing: 16)  {
                    Text("Start Immediately")
                    Spacer()
                    Toggle(isOn: $immediate, label: {})
                    .labelsHidden()
                    .foregroundStyle(.secondary)
                    .tint(.blue)
                }

                
                if self.inputMode == .string {
                    HStack(spacing: 16) {
                        Text("Rate")
                        Spacer()
                        Slider(value: $rate, in: AVSpeechUtteranceMinimumSpeechRate...AVSpeechUtteranceMaximumSpeechRate)
                        Text(String(format: "%.2f", rate))
                            .foregroundStyle(.secondary)

                    }
                    
                    HStack(spacing: 16)  {
                        Text("Pitch Multiplier")
                        Spacer()
                        Slider(value: $pitchMultiplier, in: 0.5...2.0)
                        Text(String(format: "%.2f", pitchMultiplier))
                            .foregroundStyle(.secondary)

                    }
                    
                    HStack(spacing: 16)  {
                        Text("Volume")
                        Spacer()
                        Slider(value: $volume, in: 0.0...1.0)
                        Text(String(format: "%.2f", volume))
                            .foregroundStyle(.secondary)
                    }
                }
                
                HStack(spacing: 16) {
                    Text("Pre Utterance Delay (sec)")
                        .lineLimit(1)
                        .layoutPriority(1)
                    
                    Spacer()
                    
                    TextField("", value: $preUtteranceDelay, format: .number.precision(.fractionLength(1)))
                        .keyboardType(.decimalPad)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)

                }
                
                HStack(spacing: 16) {
                    Text("Post Utterance Delay (sec)")
                        .lineLimit(1)
                        .layoutPriority(1)
                    Spacer()
                    
                    TextField("", value: $postUtteranceDelay, format: .number.precision(.fractionLength(1)))
                        .keyboardType(.decimalPad)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                }
                
                Button(action: {
                    withAnimation {
                        showSpeechSettings = false
                    }
                }, label: {
                    Text("Show Less...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                        .contentShape(ConcentricRectangle())
                })

            } else {
                Button(action: {
                    withAnimation {
                        showSpeechSettings = true
                    }
                }, label: {
                    Text("More Settings...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                        .contentShape(ConcentricRectangle())
                })
            }
        
            
        } header: {
            Button(action: {
                withAnimation {
                    showSpeechSettings.toggle()
                }
            }, label: {
                HStack(spacing: 16) {
                    Text("Speech Settings")
                    Spacer()
                    
                    Image(systemName: showSpeechSettings ? "chevron.down" : "chevron.up")
                        .fontWeight(.bold)
                }
                .contentShape(ConcentricRectangle())

            })
            .buttonStyle(.plain)
        }

    }
}
