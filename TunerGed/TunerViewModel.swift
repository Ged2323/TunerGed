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
            tunedStringIndices.removeAll()
            detectedNote = nil
            previousDetectedNote = nil
            centsDeviation = 0
            displayedCents = 0
            isInTune = false
            pitchHistory.removeAll()
            smoothedCents = 0
            inTuneHysteresis = false
            hysteresisLockFrameCount = 0
            hysteresisUnlockFrameCount = 0
            badFrameCount = 0
            lastNoteStartTime = nil
            lastNoteChangeTime = nil
            consecutiveStringFrames = 0
            pendingStringIndex = 0
            UserDefaults.standard.set(instrument.id, forKey: TunerViewModel.instrumentIdKey)
        }
    }
    var selectedStringIndex: Int = 0 {
        didSet {
            guard !autoMode else { return }
            detectedNote = instrument.strings[selectedStringIndex].note
            smoothedCents = 0
            displayedCents = 0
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

    var smoothAttackResponse: Bool = (UserDefaults.standard.object(forKey: "smoothAttackResponse") as? Bool) ?? true {
        didSet { UserDefaults.standard.set(smoothAttackResponse, forKey: "smoothAttackResponse") }
    }
    var attackWindow: Double = (UserDefaults.standard.object(forKey: "attackWindow") as? Double) ?? 0.45 {
        didSet { UserDefaults.standard.set(attackWindow, forKey: "attackWindow") }
    }
    var displayDeadband: Double = (UserDefaults.standard.object(forKey: "displayDeadband") as? Double) ?? 0.8 {
        didSet { UserDefaults.standard.set(displayDeadband, forKey: "displayDeadband") }
    }

    enum ResponseSpeed: String, CaseIterable {
        case fast, medium, smooth
        var alphaMultiplier: Double {
            switch self {
            case .fast:   return 2.2
            case .medium: return 1.5
            case .smooth: return 1.0
            }
        }
        var displayEmaFast: Double {
            switch self {
            case .fast:   return 0.45
            case .medium: return 0.28
            case .smooth: return 0.15
            }
        }
    }
    var responseSpeed: ResponseSpeed = ResponseSpeed(
        rawValue: UserDefaults.standard.string(forKey: "responseSpeed") ?? ""
    ) ?? .medium {
        didSet { UserDefaults.standard.set(responseSpeed.rawValue, forKey: "responseSpeed") }
    }

    struct TuningPreset {
        let name: String
        let responseSpeed: ResponseSpeed
        let smoothAttackResponse: Bool
        let attackWindow: Double
        let displayDeadband: Double
    }

    static let tuningPresets: [TuningPreset] = [
        TuningPreset(name: "Instant",       responseSpeed: .fast,   smoothAttackResponse: false, attackWindow: 0.00, displayDeadband: 0.0),
        TuningPreset(name: "Snappy",        responseSpeed: .fast,   smoothAttackResponse: true,  attackWindow: 0.20, displayDeadband: 0.5),
        TuningPreset(name: "Live",          responseSpeed: .fast,   smoothAttackResponse: true,  attackWindow: 0.30, displayDeadband: 0.5),
        TuningPreset(name: "Reactive",      responseSpeed: .fast,   smoothAttackResponse: true,  attackWindow: 0.45, displayDeadband: 0.8),
        TuningPreset(name: "Balanced Fast", responseSpeed: .medium, smoothAttackResponse: true,  attackWindow: 0.30, displayDeadband: 0.5),
        TuningPreset(name: "Balanced",      responseSpeed: .medium, smoothAttackResponse: true,  attackWindow: 0.45, displayDeadband: 0.8),
        TuningPreset(name: "Studio",        responseSpeed: .medium, smoothAttackResponse: true,  attackWindow: 0.60, displayDeadband: 1.2),
        TuningPreset(name: "Smooth",        responseSpeed: .smooth, smoothAttackResponse: true,  attackWindow: 0.45, displayDeadband: 0.8),
        TuningPreset(name: "Silky",         responseSpeed: .smooth, smoothAttackResponse: true,  attackWindow: 0.45, displayDeadband: 1.5),
        TuningPreset(name: "Glassy",        responseSpeed: .smooth, smoothAttackResponse: true,  attackWindow: 0.60, displayDeadband: 2.0),
        TuningPreset(name: "Mellow",        responseSpeed: .smooth, smoothAttackResponse: true,  attackWindow: 0.30, displayDeadband: 1.0),
        TuningPreset(name: "Ultra Smooth",  responseSpeed: .smooth, smoothAttackResponse: true,  attackWindow: 0.75, displayDeadband: 2.5),
    ]

    func applyPreset(_ preset: TuningPreset) {
        responseSpeed = preset.responseSpeed
        smoothAttackResponse = preset.smoothAttackResponse
        attackWindow = preset.attackWindow
        displayDeadband = preset.displayDeadband
        selectedPresetName = preset.name
        UserDefaults.standard.set(preset.name, forKey: "selectedPresetName")
    }

    var selectedPresetName: String = UserDefaults.standard.string(forKey: "selectedPresetName") ?? "Balanced"

    private(set) var detectedNote: MusicalNote? = nil
    private(set) var centsDeviation: Double = 0
    private(set) var isInTune: Bool = false
    private(set) var pitchHistory: [Double] = []
    private(set) var tunedStringIndices: Set<Int> = []

    private var smoothedCents: Double = 0
    private var displayedCents: Double = 0
    private var inTuneHysteresis: Bool = false
    private var hysteresisLockFrameCount: Int = 0
    private var hysteresisUnlockFrameCount: Int = 0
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
                displayedCents = 0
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
            guard logDist <= 1.5 else { return }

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
            let logDist = abs(log2(freqD / targetFreq))
            guard logDist <= 1.5 else { return }
        }

        let isFirstDetection = detectedNote == nil
        if isFirstDetection { lastNoteStartTime = Date() }
        detectedNote = instrument.strings[targetStringIdx].note

        // Skip deviation calculation during attack transient if smooth response enabled
        if smoothAttackResponse, let startTime = lastNoteStartTime {
            let elapsed = Date().timeIntervalSince(startTime)
            if elapsed < attackWindow { return }
        }

        let rawCents = cents(from: freqD, to: targetFreq)

        // Skip EMA if raw deviation is too large (attack harmonics), but allow
        // 2-semitone deviations for legitimate tuning changes (e.g., D vs E)
        guard abs(rawCents) <= 200 else { return }

        let raw = max(-50, min(50, rawCents))

        // Initialize smooth on first detection to prevent stale 0 from skewing direction
        if isFirstDetection {
            smoothedCents = Double(raw)
            inTuneHysteresis = false
            hysteresisLockFrameCount = 0
            hysteresisUnlockFrameCount = 0
            lastNoteChangeTime = Date()
        }

        // Reset smooth when switching to target note (prevents stale smooth from previous string)
        // Only resets if the new note is the target — filters harmonic bounces within same string
        let targetNote = instrument.strings[targetStringIdx].note
        if !isFirstDetection && previousDetectedNote != nil && previousDetectedNote != targetNote && detectedNote == targetNote {
            smoothedCents = Double(raw)
            inTuneHysteresis = false
            hysteresisLockFrameCount = 0
            hysteresisUnlockFrameCount = 0
            lastNoteChangeTime = Date()
        }

        previousDetectedNote = detectedNote

        if firstValidFrame {
            smoothedCents = raw
            inTuneHysteresis = false
            hysteresisLockFrameCount = 0
            hysteresisUnlockFrameCount = 0
        }

        // Hysteresis with debounce: require 3 consecutive frames before locking/unlocking
        if inTuneHysteresis {
            if abs(raw) >= 8 {
                hysteresisUnlockFrameCount += 1
                if hysteresisUnlockFrameCount >= 3 {
                    inTuneHysteresis = false
                    hysteresisUnlockFrameCount = 0
                    hysteresisLockFrameCount = 0
                }
            } else {
                hysteresisUnlockFrameCount = 0
            }
        } else {
            if abs(raw) < 5 {
                hysteresisLockFrameCount += 1
                if hysteresisLockFrameCount >= 3 {
                    inTuneHysteresis = true
                    hysteresisLockFrameCount = 0
                    hysteresisUnlockFrameCount = 0
                }
            } else {
                hysteresisLockFrameCount = 0
            }
        }

        // Block in-tune detection for 400ms after note change to prevent premature lock
        let blockInTune = if let changeTime = lastNoteChangeTime {
            Date().timeIntervalSince(changeTime) < 0.4
        } else {
            false
        }
        isInTune = inTuneHysteresis && abs(raw) < 5 && abs(smoothedCents) < 3 && !blockInTune
        if isInTune { tunedStringIndices.insert(targetStringIdx) }

        // EMA — pull toward 0 visually when in tune, otherwise track raw
        // Bass strings (<150Hz) have higher ZenPTrack variance, so use a lower alpha
        let bassMultiplier: Double = targetFreq < 150 ? 0.55 : 1.0
        let speedMult = responseSpeed.alphaMultiplier
        let alpha: Double
        if inTuneHysteresis {
            alpha = 0.04 * bassMultiplier * speedMult
        } else {
            switch abs(raw) {
            case 30...: alpha = 0.12 * bassMultiplier * speedMult
            case 10...: alpha = 0.08 * bassMultiplier * speedMult
            default:    alpha = 0.06 * bassMultiplier * speedMult
            }
        }
        let target = inTuneHysteresis ? 0.0 : raw
        smoothedCents = min(alpha, 1.0) * target + max(0, 1 - alpha) * smoothedCents

    }

    private func tickDisplayTimer() {
        updateFromFrequency(audio.detectedFrequency)
        guard detectedNote != nil else { return }
        if abs(smoothedCents - displayedCents) >= displayDeadband {
            let df = responseSpeed.displayEmaFast
            displayedCents = (1 - df) * displayedCents + df * smoothedCents
        }
        centsDeviation = displayedCents
        pitchHistory.append(isInTune ? 0.0 : displayedCents)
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
                displayedCents = 0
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
        if isFirstDetection { lastNoteStartTime = Date() }
        detectedNote = note

        // Skip deviation calculation during attack transient if smooth response enabled
        if smoothAttackResponse, let startTime = lastNoteStartTime {
            let elapsed = Date().timeIntervalSince(startTime)
            if elapsed < attackWindow { return }
        }

        let rawCents = cents(from: freqD, to: targetFreq)

        // Allow up to 2 semitones deviation for tuning transitions
        guard abs(rawCents) <= 200 else { return }

        let raw = max(-50, min(50, rawCents))

        // Initialize smooth on first detection to prevent stale 0 from skewing direction
        if isFirstDetection {
            smoothedCents = Double(raw)
            inTuneHysteresis = false
            hysteresisLockFrameCount = 0
            hysteresisUnlockFrameCount = 0
            lastNoteChangeTime = Date()
        }

        // Reset smooth when note changes (in chromatic mode, any detected note change)
        if !isFirstDetection && previousDetectedNote != nil && previousDetectedNote != note {
            smoothedCents = Double(raw)
            inTuneHysteresis = false
            hysteresisLockFrameCount = 0
            hysteresisUnlockFrameCount = 0
            lastNoteChangeTime = Date()
        }

        previousDetectedNote = detectedNote

        if firstValidFrame {
            smoothedCents = raw
            inTuneHysteresis = false
            hysteresisLockFrameCount = 0
            hysteresisUnlockFrameCount = 0
        }

        // Hysteresis with debounce: require 3 consecutive frames before locking/unlocking
        if inTuneHysteresis {
            if abs(raw) >= 8 {
                hysteresisUnlockFrameCount += 1
                if hysteresisUnlockFrameCount >= 3 {
                    inTuneHysteresis = false
                    hysteresisUnlockFrameCount = 0
                    hysteresisLockFrameCount = 0
                }
            } else {
                hysteresisUnlockFrameCount = 0
            }
        } else {
            if abs(raw) < 5 {
                hysteresisLockFrameCount += 1
                if hysteresisLockFrameCount >= 3 {
                    inTuneHysteresis = true
                    hysteresisLockFrameCount = 0
                    hysteresisUnlockFrameCount = 0
                }
            } else {
                hysteresisLockFrameCount = 0
            }
        }

        // Block in-tune detection for 400ms after note change to prevent premature lock
        let blockInTune = if let changeTime = lastNoteChangeTime {
            Date().timeIntervalSince(changeTime) < 0.4
        } else {
            false
        }
        isInTune = inTuneHysteresis && abs(raw) < 5 && abs(smoothedCents) < 3 && !blockInTune

        let bassMultiplier: Double = targetFreq < 150 ? 0.55 : 1.0
        let speedMult = responseSpeed.alphaMultiplier
        let baseAlpha: Double = inTuneHysteresis ? 0.05 : (abs(raw) >= 30 ? 0.18 : abs(raw) >= 10 ? 0.11 : 0.07)
        let alpha = min(baseAlpha * bassMultiplier * speedMult, 1.0)
        smoothedCents = alpha * (inTuneHysteresis ? 0.0 : raw) + (1 - alpha) * smoothedCents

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
