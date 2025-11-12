//
//  ContentView.swift
//  TapeSynth
//
//  Created by Corey Lofthus on 11/11/25.
//

import SwiftUI
import AVFoundation

struct ContentView: View {
    @State private var synth = TapeSynthesizer()
    @State private var isPlaying = false
    @State private var reelRotation: Double = 0
    
    let notes = [
        ["C3", "D3", "E3", "G3", "A3", "C4", "D4"],
        ["E4", "G4", "A4", "C5", "D5", "E5", "G5"],
        ["A5", "C6", "D6", "E6", "G6", "A6", "C7"]
    ]
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 0) {
                        // Tape Deck Design
                        ZStack {
                            // Deck Body
                            RoundedRectangle(cornerRadius: 20)
                                .fill(LinearGradient(colors: [Color(red: 0.2, green: 0.2, blue: 0.22), Color(red: 0.15, green: 0.15, blue: 0.17)], startPoint: .top, endPoint: .bottom))
                                .shadow(radius: 10)
                            
                            VStack(spacing: 20) {
                                // Reels
                                HStack(spacing: 60) {
                                    ForEach(0..<2) { i in
                                        ZStack {
                                            Circle()
                                                .fill(Color(red: 0.1, green: 0.1, blue: 0.12))
                                                .frame(width: 80, height: 80)
                                            
                                            Circle()
                                                .stroke(Color(red: 0.3, green: 0.3, blue: 0.32), lineWidth: 2)
                                                .frame(width: 70, height: 70)
                                            
                                            ForEach(0..<6) { spoke in
                                                Rectangle()
                                                    .fill(Color(red: 0.25, green: 0.25, blue: 0.27))
                                                    .frame(width: 2, height: 30)
                                                    .offset(y: -15)
                                                    .rotationEffect(.degrees(Double(spoke) * 60))
                                            }
                                            
                                            Circle()
                                                .fill(Color(red: 0.15, green: 0.15, blue: 0.17))
                                                .frame(width: 20, height: 20)
                                        }
                                        .rotationEffect(.degrees(reelRotation * (i == 0 ? 1 : -1)))
                                    }
                                }
                                .padding(.top, 30)
                                
                                // Tape Window
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color(red: 0.12, green: 0.12, blue: 0.14))
                                    .frame(height: 40)
                                    .overlay(
                                        HStack(spacing: 2) {
                                            ForEach(0..<20) { _ in
                                                Rectangle()
                                                    .fill(Color(red: 0.4, green: 0.3, blue: 0.2).opacity(0.6))
                                                    .frame(width: 8)
                                            }
                                        }
                                    )
                                    .padding(.horizontal, 40)
                                
                                // Level Indicator
                                HStack(spacing: 4) {
                                    ForEach(0..<12) { i in
                                        RoundedRectangle(cornerRadius: 2)
                                            .fill(synth.currentAmplitude > (Float(i) / 12.0) ? (i < 8 ? Color.green : Color.orange) : Color(white: 0.2))
                                            .frame(width: 20, height: 8)
                                    }
                                }
                                .padding(.bottom, 20)
                            }
                        }
                        .frame(height: 280)
                        .padding(.horizontal, 20)
                        .padding(.top, 20)
                        
                        Spacer()
                            .frame(minHeight: 20)
                    }
                }
                
                // Keyboard Pad at bottom (Text-style)
                VStack(spacing: 8) {
                    ForEach(notes, id: \.self) { row in
                        HStack(spacing: 6) {
                            ForEach(row, id: \.self) { note in
                                Button {
                                    playNote(note)
                                } label: {
                                    Text(note)
                                        .font(.system(size: 16, weight: .medium, design: .rounded))
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 50)
                                        .background(
                                            RoundedRectangle(cornerRadius: 8)
                                                .fill(Color(red: 0.7, green: 0.7, blue: 0.72))
                                                .shadow(color: .black.opacity(0.2), radius: 1, y: 2)
                                        )
                                }
                                .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: note)
                            }
                        }
                    }
                }
                .padding(20)
                .background(Color(red: 0.95, green: 0.95, blue: 0.97))
            }
            .background(Color(red: 0.95, green: 0.95, blue: 0.97))
            .navigationTitle("Tape Synth")
            .navigationBarTitleDisplayMode(.inline)
        }
        .onChange(of: synth.isGeneratingSound) { _, newValue in
            if newValue {
                withAnimation(.linear(duration: 1).repeatForever(autoreverses: false)) {
                    reelRotation += 360
                }
            } else {
                withAnimation(.easeOut(duration: 0.5)) {
                    reelRotation = 0
                }
            }
        }
    }
    
    func playNote(_ note: String) {
        let frequency = noteFrequency(note)
        synth.playTone(frequency: frequency, duration: 0.5)
    }
    
    func noteFrequency(_ note: String) -> Float {
        let noteMap: [String: Float] = [
            "C3": 130.81, "D3": 146.83, "E3": 164.81, "G3": 196.00, "A3": 220.00,
            "C4": 261.63, "D4": 293.66, "E4": 329.63, "G4": 392.00, "A4": 440.00,
            "C5": 523.25, "D5": 587.33, "E5": 659.25, "G5": 783.99, "A5": 880.00,
            "C6": 1046.50, "D6": 1174.66, "E6": 1318.51, "G6": 1567.98, "A6": 1760.00,
            "C7": 2093.00
        ]
        return noteMap[note] ?? 440.0
    }
}

@Observable class TapeSynthesizer {
    private var audioEngine: AVAudioEngine
    private var sourceNode: AVAudioSourceNode?
    private var currentFrequency: Float = 0
    private var currentPhase: Float = 0
    private var amplitude: Float = 0
    private var targetAmplitude: Float = 0
    private var wowPhase: Float = 0
    private var noisePhase: Float = 0
    var isGeneratingSound = false
    var currentAmplitude: Float = 0
    
    private let sampleRate: Double = 44100.0
    
    init() {
        audioEngine = AVAudioEngine()
        setupAudio()
    }
    
    func setupAudio() {
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playback, mode: .default)
            try audioSession.setActive(true)
        } catch {
            print("Failed to set up audio session: \(error)")
        }
        
        let mainMixer = audioEngine.mainMixerNode
        let outputFormat = mainMixer.outputFormat(forBus: 0)
        let sampleRateFloat = Float(outputFormat.sampleRate)
        
        sourceNode = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self = self else { return noErr }
            
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            
            for frame in 0..<Int(frameCount) {
                self.amplitude += (self.targetAmplitude - self.amplitude) * 0.01
                
                // Tape wow/flutter (pitch warble)
                self.wowPhase += 0.0001
                let wowModulation = sin(2.0 * Float.pi * self.wowPhase) * 0.003
                let flutter = sin(2.0 * Float.pi * self.wowPhase * 30) * 0.001
                
                // Generate tone with tape characteristics
                let modFreq = self.currentFrequency * (1.0 + wowModulation + flutter)
                var signal = sin(2.0 * Float.pi * self.currentPhase)
                
                // Add harmonics for warmth
                signal += (sin(4.0 * Float.pi * self.currentPhase) * 0.15)
                signal += (sin(6.0 * Float.pi * self.currentPhase) * 0.08)
                
                self.currentPhase += modFreq / sampleRateFloat
                if self.currentPhase > 1.0 {
                    self.currentPhase -= 1.0
                }
                
                // Tape saturation (soft clipping)
                signal = tanh(signal * 1.5)
                
                // Add tape hiss
                let noise = (Float.random(in: -1...1) * 0.015)
                
                let sample = (signal * self.amplitude * 0.5) + (noise * self.amplitude * 0.3)
                
                for buffer in ablPointer {
                    let buf = buffer.mData?.assumingMemoryBound(to: Float.self)
                    buf?[frame] = sample
                }
            }
            
            if Int(frameCount) > 0 {
                DispatchQueue.main.async {
                    self.currentAmplitude = self.amplitude
                }
            }
            
            return noErr
        }
        
        if let sourceNode = sourceNode {
            audioEngine.attach(sourceNode)
            audioEngine.connect(sourceNode, to: mainMixer, format: outputFormat)
        }
        
        audioEngine.prepare()
        
        do {
            try audioEngine.start()
        } catch {
            print("Audio engine failed to start: \(error)")
        }
    }
    
    func playTone(frequency: Float, duration: Double) {
        currentFrequency = frequency
        targetAmplitude = 1.0
        isGeneratingSound = true
        
        DispatchQueue.main.asyncAfter(deadline: .now() + (duration * 0.7)) {
            self.targetAmplitude = 0.0
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            self.isGeneratingSound = false
        }
    }
}
#Preview {
    ContentView()
}


