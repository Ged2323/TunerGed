import Foundation
import SwiftUI

@Observable
final class TunerViewModel {
    private static let instrumentIdKey = "selectedInstrumentId"
    private static let autoModeKey = "isAutoModeEnabled"
    private static let hapticsKey = "hapticsEnabled"

    var instrument: Instrument = InstrumentPresets.all.first(where: {
        $0.id == UserDefaults.standard.string(forKey: "selectedInstrumentId")
    }) ?? InstrumentPresets.guitar6Standard {
        didSet {
            print("[PHASE 1 - TUNING CHANGE] \(oldValue.name) → \(instrument.name)")
            print("  Strings: \(instrument.strings.map { $0.note.displayName }.joined(separator: ", "))")
            print("  selectedStringIndex before: \(selectedStringIndex)")
            tunedStringIndices.removeAll()
            detectedNote = nil
            previousDetectedNote = nil
            centsDeviation = 0
            isInTune = false
            pitchHistory.removeAll()
            smoothedCents = 0
            inTuneHysteresis = false
            badFrameCount = 0
            lastNoteStartTime = nil
            lastNoteChangeTime = nil
            consecutiveStringFrames = 0
            pendingStringIndex = 0
            print("  State cleared (including note-change guards)")
            UserDefaults.standard.set(instrument.id, forKey: TunerViewModel.instrumentIdKey)
        }
    }
    var selectedStringIndex: Int = 0 {
        didSet {
            guard !autoMode else { return }
            detectedNote = instrument.strings[selectedStringIndex].note
            smoothedCents = 0
            centsDeviation = 0
        }
    }
    var autoMode: Bool = (UserDefaults.standard.object(forKey: "isAutoModeEnabled") as? Bool) ?? true {
        didSet { UserDefaults.standard.set(autoMode, forKey: TunerViewModel.autoModeKey) }
    }
    var hapticsEnabled: Bool = (UserDefaults.standard.object(forKey: "hapticsEnabled") as? Bool) ?? true {
        didSet { UserDefaults.standard.set(hapticsEnabled, forKey: TunerViewModel.hapticsKey) }
    }
    var isChromatic: Bool = (UserDefaults.standard.object(forKey: "isChromatic") as? Bool) ?? false {
        didSet {
            UserDefaults.standard.set(isChromatic, forKey: "isChromatic")
            if isChromatic { tunedStringIndices.removeAll() }
        }
    }
    var a4Frequency: Double = {
        let saved = UserDefaults.standard.double(forKey: "a4Frequency")
        return saved > 0 ? saved : 440.0
    }() {
        didSet {
            MusicalNote.a4Frequency = a4Frequency
            UserDefaults.standard.set(a4Frequency, forKey: "a4Frequency")
        }
    }
    var showInstrumentPicker = false
    var showSettingsSheet = false

    var smoothAttackResponse: Bool = (UserDefaults.standard.object(forKey: "smoothAttackResponse") as? Bool) ?? false {
        didSet { UserDefaults.standard.set(smoothAttackResponse, forKey: "smoothAttackResponse") }
    }

    private(set) var detectedNote: MusicalNote? = nil
    private(set) var centsDeviation: Double = 0
    private(set) var isInTune: Bool = false
    private(set) var pitchHistory: [Double] = []
    private(set) var tunedStringIndices: Set<Int> = []

    private var smoothedCents: Double = 0
    private var inTuneHysteresis: Bool = false
    private var badFrameCount: Int = 0
    private var pendingStringIndex: Int = 0
    private var consecutiveStringFrames: Int = 0
    private var displayTimer: Timer?
    private var lastNoteStartTime: Date?
    private var previousDetectedNote: MusicalNote?
    private var lastNoteChangeTime: Date?

    let audio = AudioEngine()

    var selectedString: GuitarString {
        instrument.strings[selectedStringIndex]
    }

    var tuningDirection: TuningDirection {
        if isInTune { return .inTune }
        return centsDeviation > 0 ? .sharp : .flat
    }

    var deviationLabel: String {
        let abs = Int(abs(centsDeviation).rounded())
        switch tuningDirection {
        case .inTune: return "In tune"
        case .sharp:  return "Tune down +\(abs)"
        case .flat:   return "Tune up -\(abs)"
        }
    }

    func start() {
        MusicalNote.a4Frequency = a4Frequency
        do { try audio.start() }
        catch { }
        displayTimer?.invalidate()
        displayTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            self?.tickDisplayTimer()
        }
    }

    func stop() {
        displayTimer?.invalidate()
        displayTimer = nil
        audio.stop()
    }

    func updateFromFrequency(_ frequency: Float?) {
        if isChromatic {
            updateChromatic(frequency)
            return
        }
        let isBass = instrument.name.contains("Bass")
        let minFreq: Float = isBass ? 30 : 60
        let maxFreq: Float = isBass ? 500 : 5000
        guard let freq = frequency, freq > minFreq, freq < maxFreq else {
            badFrameCount += 1
            if badFrameCount > 25 {
                detectedNote = nil
                centsDeviation = 0
                isInTune = false
                pitchHistory.removeAll()
                consecutiveStringFrames = 0
                lastNoteStartTime = nil
            }
            return
        }
        let firstValidFrame = badFrameCount > 15
        badFrameCount = 0

        let freqD = Double(freq)
        let targetFreq: Double
        let targetStringIdx: Int

        if autoMode {
            guard let closest = instrument.strings.min(by: { a, b in
                abs(log2(freqD / a.targetFrequency)) < abs(log2(freqD / b.targetFrequency))
            }) else { return }

            let logDist = abs(log2(freqD / closest.targetFrequency))
            print("[PHASE 2 - FREQUENCY] \(String(format: "%.2f", freq)) Hz → closest: \(closest.note.displayName) (logDist=\(String(format: "%.3f", logDist)) semitones)")
            guard logDist <= 1.5 else {
                print("  ⚠ Out of range (> 1.5 semitones), ignoring")
                return
            }

            guard let idx = instrument.strings.firstIndex(where: { $0.id == closest.id }) else { return }

            // Require 3 consecutive frames on same string before switching
            if idx == pendingStringIndex {
                consecutiveStringFrames += 1
            } else {
                pendingStringIndex = idx
                consecutiveStringFrames = 1
            }

            if consecutiveStringFrames >= 5 {
                selectedStringIndex = idx
            }

            // Display note + cents against closest immediately; headstock waits for lock
            targetFreq = closest.targetFrequency
            targetStringIdx = idx
        } else {
            targetFreq = selectedString.targetFrequency
            targetStringIdx = selectedStringIndex
            print("[PHASE 2 - MANUAL MODE] selectedStringIndex=\(selectedStringIndex) selected=\(selectedString.note.displayName) target=\(String(format: "%.1f", targetFreq)) Hz")
            let logDist = abs(log2(freqD / targetFreq))
            guard logDist <= 1.5 else { return }
        }

        let isFirstDetection = detectedNote == nil
        if isFirstDetection {
            lastNoteStartTime = Date()
            print("[TunerViewModel] NEW note: \(instrument.strings[targetStringIdx].note.displayName) smoothAttack=\(smoothAttackResponse)")
        }
        detectedNote = instrument.strings[targetStringIdx].note

        // Skip deviation calculation during attack transient if smooth response enabled
        if smoothAttackResponse, let startTime = lastNoteStartTime {
            let elapsed = Date().timeIntervalSince(startTime)
            if elapsed < 0.15 {
                print("[TunerViewModel] GUARD: elapsed=\(String(format: "%.3f", elapsed))s < 0.15s — returning early")
                return
            } else {
                let rawCents = cents(from: freqD, to: targetFreq)
                let raw = max(-50, min(50, rawCents))
                print("[TunerViewModel] GUARD EXIT: elapsed=\(String(format: "%.3f", elapsed))s ≥ 0.15s — proceeding. raw=\(String(format: "%.1f", raw))¢ smooth=\(String(format: "%.1f", smoothedCents))¢")
            }
        }

        let rawCents = cents(from: freqD, to: targetFreq)

        // Skip EMA if raw deviation is too large (attack harmonics), but allow
        // 2-semitone deviations for legitimate tuning changes (e.g., D vs E)
        guard abs(rawCents) <= 200 else {
            centsDeviation = smoothedCents
            return
        }

        let raw = max(-50, min(50, rawCents))

        print("[PHASE 3 - DEVIATION] raw=\(String(format: "%.1f", rawCents))¢ (clamped: \(String(format: "%.1f", raw))¢)")

        // Initialize smooth on first detection to prevent stale 0 from skewing direction
        if isFirstDetection {
            smoothedCents = Double(raw)
            inTuneHysteresis = false
            print("  [First detection] Initialized smooth to \(String(format: "%.1f", raw))¢")
        }

        // Reset smoothing if note changed to avoid jitter on transitions
        if let prev = previousDetectedNote, prev != detectedNote {
            smoothedCents = Double(raw)
            inTuneHysteresis = false
            lastNoteChangeTime = Date()
            print("[TunerViewModel] NOTE CHANGE: \(prev.displayName) → \(detectedNote!.displayName), reset smooth to \(String(format: "%.1f", raw))¢")
        }
        previousDetectedNote = detectedNote

        if firstValidFrame {
            smoothedCents = raw
            inTuneHysteresis = false
        }

        // Hysteresis: exit uses raw (catches actual sharp/flat), entry uses smoothed (stable)
        if inTuneHysteresis {
            inTuneHysteresis = abs(raw) < 5
        } else {
            inTuneHysteresis = abs(raw) < 3
        }

        // Block in-tune detection for 400ms after note change to prevent premature lock
        let blockInTune = if let changeTime = lastNoteChangeTime {
            Date().timeIntervalSince(changeTime) < 0.4
        } else {
            false
        }
        isInTune = inTuneHysteresis && !blockInTune
        if isInTune { tunedStringIndices.insert(targetStringIdx) }

        // EMA — pull toward 0 visually when in tune, otherwise track raw
        let alpha: Double
        if inTuneHysteresis {
            alpha = 0.10
        } else {
            switch abs(raw) {
            case 30...: alpha = 0.35
            case 10...: alpha = 0.22
            default:    alpha = 0.15
            }
        }
        let target = inTuneHysteresis ? 0.0 : raw
        smoothedCents = alpha * target + (1 - alpha) * smoothedCents
        centsDeviation = smoothedCents

        let finalDir = isInTune ? "inTune" : (centsDeviation > 0 ? "sharp" : "flat")
        print("[PHASE 4 - DIRECTION] smooth=\(String(format: "%.1f", smoothedCents))¢ inTuneHyst=\(inTuneHysteresis) blockInTune=\(blockInTune) → isInTune=\(isInTune) tuneDir=\(finalDir)")
        print("[TunerViewModel] \(instrument.strings[targetStringIdx].note.displayName) raw=\(String(format: "%.1f", raw))¢ smooth=\(String(format: "%.1f", smoothedCents))¢ α=\(String(format: "%.2f", alpha)) inTune=\(isInTune) → \(finalDir)")

    }

    private func tickDisplayTimer() {
        updateFromFrequency(audio.detectedFrequency)
        guard detectedNote != nil else { return }
        pitchHistory.append(isInTune ? 0.0 : smoothedCents)
        if pitchHistory.count > 60 { pitchHistory.removeFirst() }
    }

    private func cents(from freq: Double, to target: Double) -> Double {
        1200.0 * log2(freq / target)
    }

    // MARK: - Chromatic mode

    private func updateChromatic(_ frequency: Float?) {
        guard let freq = frequency, freq > 20, freq < 8000 else {
            badFrameCount += 1
            if badFrameCount > 25 {
                detectedNote = nil
                centsDeviation = 0
                isInTune = false
                pitchHistory.removeAll()
                lastNoteStartTime = nil
            }
            return
        }
        let firstValidFrame = badFrameCount > 15
        badFrameCount = 0

        let freqD = Double(freq)
        let note = closestChromaticNote(for: freqD)
        let targetFreq = note.frequency

        let isFirstDetection = detectedNote == nil
        if isFirstDetection {
            lastNoteStartTime = Date()
            print("[TunerViewModel-Chromatic] NEW note: \(note.displayName) smoothAttack=\(smoothAttackResponse)")
        }
        detectedNote = note

        // Skip deviation calculation during attack transient if smooth response enabled
        if smoothAttackResponse, let startTime = lastNoteStartTime {
            let elapsed = Date().timeIntervalSince(startTime)
            if elapsed < 0.15 {
                print("[TunerViewModel-Chromatic] GUARD: elapsed=\(String(format: "%.3f", elapsed))s < 0.15s — returning early")
                return
            } else {
                let rawCents = cents(from: freqD, to: targetFreq)
                let raw = max(-50, min(50, rawCents))
                print("[TunerViewModel-Chromatic] GUARD EXIT: elapsed=\(String(format: "%.3f", elapsed))s ≥ 0.15s — proceeding. raw=\(String(format: "%.1f", raw))¢ smooth=\(String(format: "%.1f", smoothedCents))¢")
            }
        }

        let rawCents = cents(from: freqD, to: targetFreq)

        // Allow up to 2 semitones deviation for tuning transitions
        guard abs(rawCents) <= 200 else { centsDeviation = smoothedCents; return }

        let raw = max(-50, min(50, rawCents))

        // Initialize smooth on first detection to prevent stale 0 from skewing direction
        if isFirstDetection {
            smoothedCents = Double(raw)
            inTuneHysteresis = false
            print("[TunerViewModel-Chromatic]   [First detection] Initialized smooth to \(String(format: "%.1f", raw))¢")
        }

        // Reset smoothing if note changed to avoid jitter on transitions
        if let prev = previousDetectedNote, prev != detectedNote {
            smoothedCents = Double(raw)
            inTuneHysteresis = false
            lastNoteChangeTime = Date()
            print("[TunerViewModel-Chromatic] NOTE CHANGE: \(prev.displayName) → \(detectedNote!.displayName), reset smooth to \(String(format: "%.1f", raw))¢")
        }
        previousDetectedNote = detectedNote

        if firstValidFrame { smoothedCents = raw; inTuneHysteresis = false }

        if inTuneHysteresis {
            inTuneHysteresis = abs(raw) < 5
        } else {
            inTuneHysteresis = abs(raw) < 3
        }

        // Block in-tune detection for 400ms after note change to prevent premature lock
        let blockInTune = if let changeTime = lastNoteChangeTime {
            Date().timeIntervalSince(changeTime) < 0.4
        } else {
            false
        }
        isInTune = inTuneHysteresis && !blockInTune

        let alpha: Double = inTuneHysteresis ? 0.10 : (abs(raw) >= 30 ? 0.35 : abs(raw) >= 10 ? 0.22 : 0.15)
        smoothedCents = alpha * (inTuneHysteresis ? 0.0 : raw) + (1 - alpha) * smoothedCents
        centsDeviation = smoothedCents

        let finalDir = isInTune ? "inTune" : (centsDeviation > 0 ? "sharp" : "flat")
        print("[TunerViewModel-Chromatic] \(note.displayName) raw=\(String(format: "%.1f", raw))¢ smooth=\(String(format: "%.1f", smoothedCents))¢ α=\(String(format: "%.2f", alpha)) inTune=\(isInTune) → \(finalDir)")
    }

    private func closestChromaticNote(for frequency: Double) -> MusicalNote {
        // MIDI note number: A4 = 69, 440 Hz
        let midi = Int((69.0 + 12.0 * log2(frequency / 440.0)).rounded())
        let clamped = max(0, min(127, midi))
        let octave = (clamped / 12) - 1
        let noteIndex = clamped % 12
        let name = NoteName(rawValue: noteIndex) ?? .A
        return MusicalNote(name: name, octave: octave)
    }
}

enum TuningDirection {
    case flat, sharp, inTune
}
