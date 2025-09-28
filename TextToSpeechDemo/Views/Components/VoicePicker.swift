//
//  VoicePicker.swift
//  TextToSpeechDemo
//
//  Created by Itsuki on 2025/09/28.
//

import SwiftUI
import AVFAudio


struct VoicePicker: View {
    @Environment(TextToSpeechManager.self) private var manager
    
    @Binding var voice: AVSpeechSynthesisVoice?
        
    var body: some View {
        
        VStack(spacing: 16) {
            HStack(spacing: 16)  {
                
                Text("Voice")
                
                Spacer()
                
                Picker(selection: $voice, content: {
                    Text("Default")
                        .tag(nil as AVSpeechSynthesisVoice?)
                    ForEach(Array(manager.voicesByLanguage.keys), id: \.self, content: { key in
                        Section(key) {
                            let value: [AVSpeechSynthesisVoice] = manager.voicesByLanguage[key] ?? []
                            if value.isEmpty {
                                Text("No voice available...")
                                    .foregroundStyle(.secondary)
                            }
                            ForEach(value, id: \.identifier) { voice in
                                Text(voice.name)
                                    .tag(voice)
                            }
                        }
                    })
                }, label: {})
                .labelsHidden()
                .foregroundStyle(.secondary)
                .onAppear {
                    if let voice = self.manager.voicesAvailable.first(where: {$0.isPersonalVoice}) {
                        self.voice = voice
                    }
                }
            }
            
            HStack {
                Text("Personal Voice")
                    .foregroundStyle(.secondary)

                Spacer()
                                
                if manager.personalVoiceAuthStatus == .notDetermined {
                    Button(action: {
                        Task {
                            do {
                                try await self.manager.requestPersonalVoice()
                            } catch(let error) {
                                self.manager.error = error
                            }
                        }
                    }, label: {
                        Text("Enable")
                    })
                } else {
                    Text(manager.personalVoiceAuthStatus.description)
                        .foregroundStyle(.secondary)
                }
            }
            .font(.subheadline)

        }
    }
}
