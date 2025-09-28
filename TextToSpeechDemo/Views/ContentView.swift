//
//  ContentView.swift
//  TextToSpeechDemo
//
//  Created by Itsuki on 2025/09/26.
//

import SwiftUI

enum TextInputMode {
    case string
    case ssml
}

struct ContentView: View {
    @State private var manager = TextToSpeechManager()
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 48) {
                
                VStack(spacing: 16) {

                    NavigationLink(destination: {
                        BasicSpeakingView()
                            .environment(self.manager)
                    }, label: {
                        Text("Basic Speaking")
                    })


                    Text("""
                    - Speak text, either a string or SSML.
                    - Control speech such as pausing, resuming, and cancelling.
                    - Manage Voices. Choose from available ones and enable personal voices.
                    - Spoken portion text Highlighting.
                    """)
                    .multilineTextAlignment(.leading)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
                
                Divider()
                
                VStack(spacing: 16) {
                    
                    NavigationLink(destination: {
                        SpeakingAndProcessingView()
                            .environment(self.manager)
                    }, label: {
                        Text("With Recording & Processing")
                    })

                    Text("""
                    - Get generated speech as buffer.
                    - Play buffer.
                    - Add effect such as delay and reverb to speech.
                    - Record the speech, pre-processing and post-processing.
                    """)
                    .multilineTextAlignment(.leading)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
            }
            .navigationLinkIndicatorVisibility(.hidden)
            .buttonStyle(.glassProminent)
            .padding()
            .padding(.top, 48)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(.yellow.opacity(0.1))
            .navigationTitle("Speech To Text")
            .navigationBarTitleDisplayMode(.large)
            .alert("Oops!", isPresented: $manager.showError, actions: {
                Button(action: {
                    manager.showError = false
                }, label: {
                    Text("OK")
                })
            }, message: {
                Text(String("\(manager.error, default: "Unknown error.")"))
            })

        }

    }
}
