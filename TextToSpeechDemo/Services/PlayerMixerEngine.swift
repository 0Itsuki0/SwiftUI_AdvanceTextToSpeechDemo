//
//  PlayerMixerEngine.swift
//  TextToSpeechDemo
//
//  Created by Itsuki on 2025/09/28.
//

import AVFAudio
import SwiftUI

// `nonisolated` required because
// `installTap(onBus:bufferSize:format:block:)`: https://developer.apple.com/documentation/avfaudio/avaudionode/installtap(onbus:buffersize:format:block:) will crash if called from the main thread
@Observable
nonisolated final class PlayerMixerEngine {
    var delayTime: TimeInterval = 2.0 {
        didSet {
            self.delay.delayTime = delayTime
        }
    }
    var wetDryMix: Float = 40 {
        didSet {
            self.reverb.wetDryMix = self.wetDryMix
        }
    }
    
    // output format of the mainMixerNode.
    // We need this for creating an AVAudioFile for recording the post-processing audio buffers.
    let outputFormat: AVAudioFormat

    let outputTapEvents: AsyncStream<(AVAudioPCMBuffer, AVAudioTime)>
    private let outputTapEventsContinuation: AsyncStream<(AVAudioPCMBuffer, AVAudioTime)>.Continuation
    
    private let audioEngine = AVAudioEngine()
    
    private let playerNode = AVAudioPlayerNode()
    private let delay = AVAudioUnitDelay()
    private let reverb = AVAudioUnitReverb()
    
    @ObservationIgnored
    private var setupBufferFormat: AVAudioFormat? = nil
            
    init() {
        (self.outputTapEvents, self.outputTapEventsContinuation) = AsyncStream.makeStream(of: (AVAudioPCMBuffer, AVAudioTime).self)
        self.outputFormat = self.audioEngine.mainMixerNode.outputFormat(forBus: 0)
    }
    
    deinit {
        self.stopPlaying()
    }


    private func setupEngineIfNeeded(format: AVAudioFormat) {
        if self.setupBufferFormat != nil && self.setupBufferFormat == format {
            return
        }
        
        self.audioEngine.attach(playerNode)
        self.audioEngine.attach(delay)
        self.audioEngine.attach(reverb)

        reverb.loadFactoryPreset(.largeHall)
        delay.delayTime = self.delayTime
        reverb.wetDryMix = self.wetDryMix
        
        let mixerNode = self.audioEngine.mainMixerNode
        mixerNode.outputVolume = 1.0

        self.audioEngine.disconnectNodeInput(delay)
        self.audioEngine.disconnectNodeInput(reverb)
        self.audioEngine.disconnectNodeInput(mixerNode)
        
        // We need to connect with the buffer format from the `toBufferCallback` of the AVSpeechSynthesizer.write function instead of playerNode.outputFormat(forBus: 0)
        // Otherwise, the app might crash due to unmatched format, such as channel count and etc.
        self.audioEngine.connect(playerNode, to: delay, format: format)
        self.audioEngine.connect(delay, to: reverb, format: format)
        self.audioEngine.connect(reverb, to: mixerNode, format: format)
        
        mixerNode.removeTap(onBus: 0)
        mixerNode.installTap(onBus: 0, bufferSize: 1024, format: format) { (buffer: AVAudioPCMBuffer, time: AVAudioTime) in
            self.outputTapEventsContinuation.yield((buffer, time))
        }
        
        self.setupBufferFormat = format
    }
    
    
    func playBuffer(_ buffer: AVAudioPCMBuffer) throws {
        
        // has to use the buffer format instead of playerNode.outputFormat(forBus: 0)
        // Otherwise, the app might crash due to unmatched format, such as channel count and etc.
        self.setupEngineIfNeeded(format: buffer.format)

        self.playerNode.scheduleBuffer(buffer, at: nil)
                
        if !audioEngine.isRunning {
            self.audioEngine.prepare()
            try audioEngine.start()
        }
        
        // start player after audio engine start
        if !self.playerNode.isPlaying {
            self.playerNode.play()
        }
    }

    func pausePlaying() {
        self.playerNode.pause()
        self.audioEngine.pause()
    }
    
    func resumePlaying() throws {
        try self.audioEngine.start()
        self.playerNode.play()
    }
    
    
    func stopPlaying() {
        // stop player before stopping audio engine
        self.playerNode.stop()
        
        self.audioEngine.stop()
                
        // resets all audio nodes in the audio engine.
        // ie: same as calling AVAudioNode.reset() on all the individual nodes.
        // For example, use it to silence reverb and delay tails.
        //
        // this function will not detach/disconnect any nodes, nor set any parameters back to the default value
        self.audioEngine.reset()
        
    }
}
