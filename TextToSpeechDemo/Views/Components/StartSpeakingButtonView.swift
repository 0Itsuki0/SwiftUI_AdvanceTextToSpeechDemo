//
//  StartSpeakingButtonView.swift
//  TextToSpeechDemo
//
//  Created by Itsuki on 2025/09/28.
//


import SwiftUI
import AVFAudio


struct StartSpeakingButtonView: View {
    @Environment(TextToSpeechManager.self) private var manager
    
    var withEffect: Bool

    @Binding var inputMode: TextInputMode
    @Binding var text: String
    @Binding var immediate: Bool
    @Binding var voice: AVSpeechSynthesisVoice?
    @Binding var rate: Float
    @Binding var pitchMultiplier: Float
    @Binding var volume: Float
    @Binding var preUtteranceDelay: TimeInterval
    @Binding var postUtteranceDelay: TimeInterval

    var body: some View {
        Section {
            Button(action: {
                if self.inputMode == .string {
                    manager.speakText(
                        string: self.text,
                        immediate: self.immediate,
                        withEffect: self.withEffect,
                        voice: self.voice,
                        rate: self.rate,
                        pitchMultiplier: self.pitchMultiplier,
                        volume: self.volume,
                        preUtteranceDelay: self.preUtteranceDelay,
                        postUtteranceDelay: self.postUtteranceDelay
                    )
                } else {
                    do {
                        try manager.speakText(
                            ssml: self.text,
                            immediate: self.immediate,
                            withEffect: self.withEffect,
                            voice: self.voice,
                            preUtteranceDelay: self.preUtteranceDelay,
                            postUtteranceDelay: self.postUtteranceDelay
                        )
                    } catch(let error) {
                        manager.error = error
                    }
                }
            }, label: {
                Text("Add To Speaker")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(ConcentricRectangle())
            })
            .buttonStyle(.borderless)
            .fontWeight(.semibold)
            .foregroundStyle(.white)
            .listRowInsets(.all, 0)
            .listRowBackground(Color.blue)
        }
    }
}
