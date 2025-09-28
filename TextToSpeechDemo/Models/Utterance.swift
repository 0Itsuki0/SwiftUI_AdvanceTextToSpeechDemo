//
//  Utterance.swift
//  TextToSpeechDemo
//
//  Created by Itsuki on 2025/09/28.
//


import AVFAudio
import SwiftUI

// MARK: Utterance
// Wrapper around AVSpeechUtterance for custom management
@dynamicMemberLookup
struct Utterance: Identifiable, Equatable, Hashable {
    enum State {
        case enqueued
        case playing
        case paused
        case finished
    }
    
    let id: UUID = UUID()
    var speechUtterance: AVSpeechUtterance
    
    // SSML representation cannot be retrieved from AVSpeechUtterance
    // However, We will need this because that is what the currentlySpeakingRange based on.
    //
    // If we passed in an ssml representation while creating the AVSpeechUtterance, for example, <speak>Hello</speak>
    // `speechString` will only contains the pure string without any tags, ie: Hello;
    // and if we try to inspect `attributedSpeechString`, our app will crash.
    var ssmlRepresentation: String?
    var currentlySpeakingRange: NSRange?
    
    // keep track of the utterance state, ie: whether it is being played or not
    // Not used in this demo
    var state: State = .enqueued
    
    // keep a reference to all buffers in case re-use is needed.
    // Not used in this demo.
    var buffers: [AVAudioPCMBuffer] = []
    var bufferGenerationFinished = false
    
    var displayString: AttributedString {
        var attributeString: AttributedString = ssmlRepresentation == nil ?
        AttributedString(self.speechUtterance.speechString) :
        AttributedString(self.ssmlRepresentation!)
            
        attributeString.foregroundColor = .secondary
        
        // the `currentlySpeakingRange` provided by the delegate function is based on what we used to create the utterance, ie: plain string, attributed string, or ssml
        // therefore, we need to use that to retrieve the actual range for highlight
        if let nsRange = currentlySpeakingRange, let range = Range(nsRange, in: attributeString) {
            attributeString[range].foregroundColor = .red

        }
        return attributeString
    }
    
    init(_ speechUtterance: AVSpeechUtterance, ssmlRepresentation: String?) {
        self.speechUtterance = speechUtterance
        self.ssmlRepresentation = ssmlRepresentation
        self.currentlySpeakingRange = nil
    }
    
    subscript<T>(dynamicMember keyPath: KeyPath<AVSpeechUtterance, T>) -> T {
        return speechUtterance[keyPath: keyPath]
    }
}
