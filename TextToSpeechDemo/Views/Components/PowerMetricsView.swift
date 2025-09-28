//
//  PowerMetricsView.swift
//  TextToSpeechDemo
//
//  Created by Itsuki on 2025/09/27.
//


import SwiftUI
import AVFAudio

struct PowerMetricsView: View {
    var powerLevels: [PowerLevel]
    
    private let total = AVAudioPCMBuffer.kMaxLevel - AVAudioPCMBuffer.kMinLevel

    var body: some View {

        VStack(alignment: .leading, spacing: 24) {
  

            ForEach(powerLevels, id: \.self) { metric in
                
                let linearAverage = metric.average.linearPower
                let linearPeak = metric.peak.linearPower
                
                VStack {
                    Text(String("Channel (Bus): \(metric.channel)"))
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    ProgressView(value: linearAverage, total: total, label: {
                        Text("Average Power: \(metric.average.powerString)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    })
                    .frame(height: 36)

                    ProgressView(value: linearPeak, total: total, label: {
                        Text("Peak Power: \(metric.peak.powerString)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    })
                    .frame(height: 36)

                }

            }

        }
    }
}

