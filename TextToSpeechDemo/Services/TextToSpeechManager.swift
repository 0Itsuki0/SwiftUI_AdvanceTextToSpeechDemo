//
//  TextToSpeechManager.swift
//  TextToSpeechDemo
//
//  Created by Itsuki on 2025/09/26.
//

import SwiftUI
import AVFAudio
import Combine
import UniformTypeIdentifiers


// MARK: Type for speaker state
// when synthesize with speak(_:), reflecting the synthesizer state
// when using write(_:), reflecting the player state
extension TextToSpeechManager {
    enum SpeakerState {
        case started
        case paused
        case stopped
    }
}

// MARK: Types for Related Errors
extension TextToSpeechManager {
    enum PersonalVoiceAuthError: Error {
        case unsupported
        case denied
        case unknown
    }
    
    enum SpeechSynthesisError: Error {
        case failedToCreateUtterance
        case failedToResumeSpeaking
    }
}

@Observable
class TextToSpeechManager: NSObject {

    private(set) var personalVoiceAuthStatus = AVSpeechSynthesizer.personalVoiceAuthorizationStatus
    
    var error: Error? {
        didSet {
            if let error = self.error {
                print(error)
                self.showError = true
            }
        }
    }

    var showError: Bool = false {
        didSet {
            if !showError {
                self.error = nil
            }
        }
    }
    
    var voicesByLanguage: [String: [AVSpeechSynthesisVoice]] {
        Dictionary(grouping: self.voicesAvailable, by: { voice in
            voice.language
        })
    }
    
    private(set) var voicesAvailable: [AVSpeechSynthesisVoice] = AVSpeechSynthesisVoice.speechVoices()

    
    // when synthesize with speak(_:), reflecting the synthesizer state
    // when using write(_:), reflecting the player state
    private(set) var speakerState: SpeakerState = .stopped {
        didSet {
            if self.speakerState == .stopped {
                self.utterances = []
                self.playerOutput = nil
            }
        }
    }
    
    // for effect mixing
    var delayTime: TimeInterval {
        get {
            self.playerMixer.delayTime
        }
        set {
            self.playerMixer.delayTime = newValue
        }
    }
    
    // The range of valid values is 0.0% to 100.0%.
    var wetDryMix: Float {
        get {
            self.playerMixer.wetDryMix
        }
        set {
            self.playerMixer.wetDryMix = newValue
        }
    }
    
    private(set) var utterances: [Utterance] = []
    private(set) var isRecording: Bool = false
    private(set) var playerOutput: ([PowerLevel])? = nil

    private var isMixing: Bool = false {
        didSet {
            if !self.isMixing {
                self.stopRecording()
            }
        }
    }
    
    private var isUsingPlayerMixer: Bool {
        return self.isRecording || self.isMixing
    }
    
    // for monitoring changes on available voices
    @ObservationIgnored
    private var cancellable: AnyCancellable?
    
    private let playerMixer = PlayerMixerEngine()
    
    private let synthesizer = AVSpeechSynthesizer()
    
    private let audioSession: AVAudioSession = AVAudioSession.sharedInstance()

    
    @ObservationIgnored
    private var preProcessAudioFile: AVAudioFile?
    let preProcessDestinationURL: URL = FileManager.default.temporaryDirectory.appendingPathComponent("preProcessRecording", conformingTo: .mpeg4Audio)
    
    @ObservationIgnored
    private var postProcessAudioFile: AVAudioFile?
    let postProcessDestinationURL: URL = FileManager.default.temporaryDirectory.appendingPathComponent("postProcessRecording", conformingTo: .mpeg4Audio)

    @ObservationIgnored
    private var playerTask: Task<Void, Error>?

    
    override init() {
        super.init()
        
        do {
            try self.setupAudioSession()
            self.synthesizer.delegate = self
            
            self.removeExistingAudioFiles()

            self.playerTask = Task {
                for await (buffer, _) in playerMixer.outputTapEvents {
                    if self.isRecording {
                        try self.postProcessAudioFile?.write(from: buffer)
                    }
                    if self.isUsingPlayerMixer, self.speakerState == .started {
                        self.playerOutput = buffer.powerLevel
                    }
                }
            }

        } catch(let error) {
            self.error = error
        }
    }
    
    deinit {
        try? self.restoreAudioSession()
        self.cancellable?.cancel()
        self.playerTask?.cancel()
        self.playerTask = nil
    }

}


// MARK: Basic Text to speech functionality
extension TextToSpeechManager {
    
    // - immediate: whether to stop (cancel) any current AVSpeechUtterance and start speaking immediately
    // - voice: The voice the speech synthesizer uses when speaking the utterance.
    //      If not specified, the speech synthesizer uses the system’s default voice to speak the utterance.
    // - rate: The rate the speech synthesizer uses when speaking the utterance.
    //      a decimal representation within the range of AVSpeechUtteranceMinimumSpeechRate and AVSpeechUtteranceMaximumSpeechRate.
    //      Lower values correspond to slower speech, and higher values correspond to faster speech.
    //      The default value is AVSpeechUtteranceDefaultSpeechRate.
    // - pitchMultiplier: The baseline pitch the speech synthesizer uses when speaking the utterance.
    //      a value within the range of 0.5 for lower pitch to 2.0 for higher pitch. The default value is 1.0.
    // - volume: volume the speech synthesizer uses when speaking the utterance.
    //      a value within the range of 0.0 for silent to 1.0 for loudest volume. The default value is 1.0.
    // - preUtteranceDelay: The amount of time the speech synthesizer pauses before speaking the utterance.
    // - postUtteranceDelay: The amount of time the speech synthesizer pauses after speaking an utterance before handling the next utterance in the queue.
    //      When multiple utterances exist in the queue, the speech synthesizer pauses a minimum amount of time equal to the sum of the current utterance’s postUtteranceDelay and the next utterance’s preUtteranceDelay.
    func speakText(
        string: String,
        immediate: Bool = false,
        withEffect: Bool = false,
        voice: AVSpeechSynthesisVoice? = nil,
        rate: Float = AVSpeechUtteranceDefaultSpeechRate,
        pitchMultiplier: Float = 1.0,
        volume: Float = 1.0,
        preUtteranceDelay: TimeInterval = 0.0,
        postUtteranceDelay: TimeInterval = 0.0
    ) {
        let utterance = AVSpeechUtterance(string: string)

        // Configure the utterance.
        utterance.voice = voice
        utterance.rate = rate
        utterance.pitchMultiplier = pitchMultiplier
        utterance.volume = volume
        utterance.preUtteranceDelay = preUtteranceDelay
        utterance.postUtteranceDelay = postUtteranceDelay
        
        if immediate {
            self.stopSpeaking(true)
        }
        
        let _utterance = Utterance(utterance, ssmlRepresentation: nil)
        if !withEffect && !self.isRecording {
            self.speak(_utterance)
        } else {
            self.write(_utterance)
        }
    }
    
    
    // NOTE:
    // Speech utterance properties that affect the [prosody](https://www.w3.org/TR/speech-synthesis/#S3.2.4) of a voice, such as its rate and pitchMultiplier, don’t apply to an utterance that uses an SSML representation.
    func speakText(
        ssml: String,
        immediate: Bool = false,
        withEffect: Bool = false,
        voice: AVSpeechSynthesisVoice? = nil,
        preUtteranceDelay: TimeInterval = 0.0,
        postUtteranceDelay: TimeInterval = 0.0
    ) throws {
        guard let utterance = AVSpeechUtterance(ssmlRepresentation: ssml) else {
            throw SpeechSynthesisError.failedToCreateUtterance
        }

        // Configure the utterance.
        utterance.voice = voice
        utterance.preUtteranceDelay = preUtteranceDelay
        utterance.postUtteranceDelay = postUtteranceDelay
        
        if immediate {
            self.stopSpeaking(true)
        }
        
        let _utterance = Utterance(utterance, ssmlRepresentation: ssml)
        if !withEffect && !self.isRecording {
            self.speak(_utterance)
        } else {
            self.write(_utterance)
        }
    }
    
    
    private func speak(_ utterance: Utterance) {
        self.isMixing = false
        self.speakerState = .started
        
        self.synthesizer.speak(utterance.speechUtterance)
        self.utterances.append(utterance)
    }
    
    // Couple notes on write(_:toBufferCallback:toMarkerCallback:) function.
    // - Delegate functions will not be invoked at the correct timing, ie: all the functions will almost be called immediately at the same time
    //      - We will not be able to know when an utterance actually start, stopped or pause using those functions
    //      - Also, since we are pass in buffer by buffer to the play nodes, we cannot use the completionHandler on scheduleBuffer(_:at:options:completionHandler:) to detect whether an entire utterance is finished.
    // - toMarkerCallback seems to never be invoked
    //      - We will not be able to high light the text correctly
    private func write(_ utterance: Utterance) {
        self.isMixing = true
        self.speakerState = .started
        self.utterances.append(utterance)
        
        self.synthesizer.write(utterance.speechUtterance, toBufferCallback: {[weak self] buffer in
            guard let self else { return }
            if let buffer = buffer as? AVAudioPCMBuffer {
                if let index = self.utterances.firstIndex(where: {$0.id == utterance.id}) {
                    self.utterances[index].buffers.append(buffer)
                }
                do {
                    if self.isRecording  {
                        if self.preProcessAudioFile == nil {
                            let audioFile = try AVAudioFile(forWriting: self.preProcessDestinationURL, settings: buffer.format.settings)
                            self.preProcessAudioFile = audioFile
                        }
                        
                        try self.preProcessAudioFile?.write(from: buffer)
                    }
                    
                    try self.playerMixer.playBuffer(buffer)
                } catch (let error) {
                    self.error = error
                    self.playerMixer.stopPlaying()
                }
            }
        }, toMarkerCallback: { markers in
            // never invoked?
        })
    }
    
}


// MARK: Manage Voices
extension TextToSpeechManager {
    
    private func setupVoiceChangeNotification() {
        self.cancellable = AVSpeechSynthesizer.availableVoicesDidChangeNotification.publisher.receive(
            on: DispatchQueue.main
        ).sink { _ in
            self.voicesAvailable = AVSpeechSynthesisVoice.speechVoices()
        }
    }
    
    func requestPersonalVoice() async throws {
        self.personalVoiceAuthStatus = AVSpeechSynthesizer.personalVoiceAuthorizationStatus
        switch self.personalVoiceAuthStatus {
        case .authorized:
            return
        case .unsupported:
            throw PersonalVoiceAuthError.unsupported
        case .denied:
            throw PersonalVoiceAuthError.denied
        case .notDetermined:
            self.personalVoiceAuthStatus = await AVSpeechSynthesizer.requestPersonalVoiceAuthorization()
            if self.personalVoiceAuthStatus != .authorized {
                throw PersonalVoiceAuthError.denied
            }
        @unknown default:
            throw PersonalVoiceAuthError.unknown
        }
    }
    
}


// MARK: Speech synthesizer and player control
extension TextToSpeechManager {
    func stopSpeaking(_ immediate: Bool) {
        self.synthesizer.stopSpeaking(at: immediate ? .immediate : .word)
        self.playerMixer.stopPlaying()
        self.speakerState = .stopped
    }
    
    func pauseSpeaking(_ immediate: Bool) {
        self.synthesizer.pauseSpeaking(at: immediate ? .immediate : .word)
        self.playerMixer.pausePlaying()
        self.speakerState = .paused
    }
    
    func resumeSpeaking() throws {
        let success = self.synthesizer.continueSpeaking()
        // in the case of speaking with player,
        // the synthesizer will probably be already finished and therefore calling continueSpeaking will return false.
        if !success && !self.isUsingPlayerMixer {
            throw SpeechSynthesisError.failedToResumeSpeaking
        }
        try self.playerMixer.resumePlaying()
        self.speakerState = .started
    }
}



// MARK: Manage recording
extension TextToSpeechManager {
    
    func startRecording() throws {
        print(#function)
        guard !self.isRecording else  {
            return
        }

        self.stopRecording()
        
        self.removeExistingAudioFiles()
        
        // use the mainMixerNode Output format instead of the format of the buffer,
        // otherwise, writing will fail with the following Error
        // Error Domain=com.apple.coreaudio.avfaudio Code=-50 "(null)" UserInfo={failed call=ExtAudioFileWrite(_impl->_extAudioFile, buffer.frameLength, buffer.audioBufferList)}
        let format = self.playerMixer.outputFormat
        
        // only setting up post-processing one here.
        // pre-processing one will need the input buffer format
        let postProcessFile = try AVAudioFile(forWriting: postProcessDestinationURL, settings: format.settings)
        
        self.postProcessAudioFile = postProcessFile
                
        self.isRecording = true
    }
    
    func stopRecording() {
        self.isRecording = false
        self.preProcessAudioFile?.close()
        self.preProcessAudioFile = nil
        self.postProcessAudioFile?.close()
        self.postProcessAudioFile = nil
    }
    
    private func removeFile(_ url: URL) {
        if url.fileExists {
            try? FileManager.default.removeItem(at: url)
        }
    }
    
    func removeExistingAudioFiles() {
        self.removeFile(self.preProcessDestinationURL)
        self.removeFile(self.postProcessDestinationURL)
    }
}


// MARK: Manage Audio Session
extension TextToSpeechManager {
    private func setupAudioSession() throws {
        try self.audioSession.setCategory(.playback, mode: .voicePrompt, options: [.duckOthers])
        try self.audioSession.setActive(true, options: .notifyOthersOnDeactivation)
    }
    
    
    private func restoreAudioSession() throws {
        try self.audioSession.setActive(false, options: .notifyOthersOnDeactivation)
    }
}




// Delegate Functions Only reflect the timing correctly when using speak(_:)
// In the case of using write, didFinish will be called almost immediately after didStart.
extension TextToSpeechManager: AVSpeechSynthesizerDelegate {
    private func assignUtteranceValue<T: Any>(_ utterance: AVSpeechUtterance, keyPath: WritableKeyPath<Utterance, T>, value: T) {
        if let firstIndex = self.utterances.firstIndex(where: {$0.speechUtterance == utterance}) {
            self.utterances[firstIndex][keyPath: keyPath] = value
        }
    }
    
    private func removeUtterance(_ utterance: AVSpeechUtterance) {
        if let firstIndex = self.utterances.firstIndex(where: {$0.speechUtterance == utterance}) {
            self.utterances.remove(at: firstIndex)
        }
    }

    
    // Tells the delegate when the synthesizer begins speaking an utterance.
    //
    // If the utterance’s preUtteranceDelay property is greater than zero, the system calls this method after the delay completes and speech begins.
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        print(#function)
        guard !self.isUsingPlayerMixer else {
            return
        }
        self.assignUtteranceValue(utterance, keyPath: \.state, value: .playing)
    }
    
    // Tells the delegate when the synthesizer pauses while speaking an utterance.
    //
    // The system only calls this method if a speech synthesizer is speaking an utterance and the system calls its pauseSpeaking(at:) method.
    // The system doesn’t call this method if the synthesizer is in a delay between utterances when speech pauses.
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didPause utterance: AVSpeechUtterance) {
        print(#function)
        guard !self.isUsingPlayerMixer else {
            return
        }
        self.assignUtteranceValue(utterance, keyPath: \.state, value: .paused)

    }

    // Tells the delegate when the synthesizer resumes speaking an utterance after pausing.
    //
    // The system only calls this method if a speech synthesizer pauses speaking and the system calls its pauseSpeaking(at:) method.
    // The system doesn’t call this method if the synthesizer pauses while in a delay between utterances.
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didContinue utterance: AVSpeechUtterance) {
        print(#function)
        guard !self.isUsingPlayerMixer else {
            return
        }
        self.assignUtteranceValue(utterance, keyPath: \.state, value: .playing)

    }
    
    
    // Tells the delegate when the synthesizer finishes speaking an utterance.
    //
    // The system ignores the final utterance’s postUtteranceDelay and calls this method immediately when speech ends.
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        print(#function)
        if self.isUsingPlayerMixer {
            self.assignUtteranceValue(utterance, keyPath: \.bufferGenerationFinished, value: true)
        } else {
            self.removeUtterance(utterance)
            // if instead of removing it, we want to keep the reference, we can assign the state to finished by uncommenting the following
            // self.assignUtteranceValue(utterance, keyPath: \.state, value: .finished)
        }
    }
    
    // Tells the delegate when the synthesizer cancels speaking an utterance.
    //
    // The system only calls this method if a speech synthesizer is speaking an utterance and the system calls its stopSpeaking(at:) method.
    // The system doesn’t call this method if the synthesizer is in a delay between utterances when speech stops, and it doesn’t call it for unspoken utterances.
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        print(#function)
        guard !self.isUsingPlayerMixer else {
            return
        }
        self.removeUtterance(utterance)
    }


    // Tells the delegate when the synthesizer is about to speak a portion of an utterance’s text.
    //
    // Implement this method if you want to provide a user interface to visually highlight each word as the synthesizer speaks it.
    //
    // in the case of synthesizing with write, this function will not be called at the correct timing, ie: when we actually playing
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange, utterance: AVSpeechUtterance) {
        print(#function)
        guard !self.isUsingPlayerMixer else {
            return
        }
        self.assignUtteranceValue(utterance, keyPath: \.currentlySpeakingRange, value: characterRange)
    }
    
    
    // Tells the delegate when the synthesizer is about to speak a marker of an utterance’s text.
    //
    // AVSpeechSynthesisMarker: An object that contains information about the synthesized audio.
    // We can use the `textRange` property to provide a user interface to visually highlight each word as the synthesizer speaks it as well.
    // The `textRange` will have the same value as the `characterRange` in the `willSpeakRangeOfSpeechString` function above.
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeak marker: AVSpeechSynthesisMarker, utterance: AVSpeechUtterance) {
        print(#function)
    }
    
}
