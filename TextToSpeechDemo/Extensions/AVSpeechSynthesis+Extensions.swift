//
//  AVSpeechSynthesis+Extensions.swift
//  TextToSpeechDemo
//
//  Created by Itsuki on 2025/09/28.
//

import AVFAudio

extension AVSpeechSynthesisVoice {
    var isPersonalVoice: Bool {
        self.voiceTraits.contains(.isPersonalVoice)
    }
    
    var defaultVoice: AVSpeechSynthesisVoice? {
        let languageCode = Self.currentLanguageCode()
        return AVSpeechSynthesisVoice(language: languageCode)
    }
}

extension AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus {
    var description: String {
        switch self {
        case .notDetermined:
            ""
        case .denied:
            "Denied"
        case .unsupported:
            "Unsupported"
        case .authorized:
            "Enabled"
        @unknown default:
            "Unknown"
        }
    }
}
