import Foundation
import Testing
@testable import TunerGed

/// End-to-end DSP check: a synthetic sine of known frequency should be
/// tracked back to that frequency by `ZenPTrack` (which drives `ZenFFT`).
///
/// This exercises the real pitch path used by `AudioEngine`, with no audio
/// session or hardware. Tolerance is expressed in cents; ±50 cents (a
/// quarter-tone) absorbs the tracker's warm-up and pure-tone bias while still
/// catching octave errors or a broken pipeline.
@Suite("Pitch tracking (ZenPTrack)")
struct PitchTrackingTests {

    private let sampleRate = 44_100.0
    private let toleranceCents = 50.0

    /// Feed `seconds` of a pure sine into a fresh tracker; return the last
    /// non-zero fundamental it reports (Hz), or 0 if it never locked on.
    private func detectedPitch(forSineAt freq: Double, seconds: Double = 0.7) -> Double {
        var track = ZenPTrack(sampleRate: sampleRate, hopSize: 2048, peakCount: 20)
        let total = Int(sampleRate * seconds)
        let omega = 2.0 * Double.pi * freq / sampleRate
        var pitch = 0.0
        var amplitude = 0.0
        var last = 0.0
        for i in 0..<total {
            let sample = Float(0.5 * sin(omega * Double(i)))
            track.compute(bufferValue: sample, pitch: &pitch, amplitude: &amplitude)
            if pitch > 0 { last = pitch }
        }
        return last
    }

    private func centsError(detected: Double, expected: Double) -> Double {
        abs(1200.0 * log2(detected / expected))
    }

    @Test("Tracks pure tones across the instrument range",
          arguments: [
            196.00,  // G3
            261.63,  // C4
            440.00,  // A4 concert pitch
            587.33,  // D5
          ])
    func tracksPureTone(_ freq: Double) {
        let detected = detectedPitch(forSineAt: freq)
        #expect(detected > 0, "tracker never reported a pitch for \(freq) Hz")
        #expect(centsError(detected: detected, expected: freq) < toleranceCents,
                "detected \(detected) Hz for \(freq) Hz tone")
    }

    @Test("Reports no pitch for silence")
    func silenceProducesNoPitch() {
        var track = ZenPTrack(sampleRate: sampleRate, hopSize: 2048, peakCount: 20)
        var pitch = 0.0
        var amplitude = 0.0
        var maxPitch = 0.0
        for _ in 0..<Int(sampleRate * 0.5) {
            track.compute(bufferValue: 0, pitch: &pitch, amplitude: &amplitude)
            maxPitch = max(maxPitch, pitch)
        }
        // AudioEngine gates on amplitude/pitch; on pure silence the tracker
        // should not manufacture a strong fundamental.
        #expect(maxPitch < 20.0 || amplitude < 0.005)
    }
}
