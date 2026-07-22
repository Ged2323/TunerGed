import Foundation
import Testing
@testable import TunerGed

/// Note, cents, and instrument-preset math.
///
/// Serialized because `MusicalNote.a4Frequency` is global mutable state:
/// the calibration tests mutate it, and parallel execution would let those
/// mutations leak into the fixed-reference tests. Each mutating test restores
/// the 440 Hz default in `defer`.
@Suite("Tuner note & frequency math", .serialized)
struct TunerModelsTests {

    /// 1200 · log2(f / target) — deviation in cents.
    private func cents(_ freq: Double, from target: Double) -> Double {
        1200.0 * log2(freq / target)
    }

    // MARK: - Reference pitch

    @Test("A4 is the 440 Hz reference")
    func a4IsReferencePitch() {
        MusicalNote.a4Frequency = 440
        defer { MusicalNote.a4Frequency = 440 }
        #expect(abs(MusicalNote(name: .A, octave: 4).frequency - 440.0) < 0.0001)
    }

    @Test("Octaves halve and double the frequency")
    func octaveRelationships() {
        MusicalNote.a4Frequency = 440
        defer { MusicalNote.a4Frequency = 440 }
        #expect(abs(MusicalNote(name: .A, octave: 2).frequency - 110.0) < 0.0001)
        #expect(abs(MusicalNote(name: .A, octave: 5).frequency - 880.0) < 0.0001)
    }

    @Test("Well-known note frequencies land within 0.1 Hz")
    func knownNoteFrequencies() {
        MusicalNote.a4Frequency = 440
        defer { MusicalNote.a4Frequency = 440 }
        // Low E (guitar string 6→1 low), middle C, concert A.
        #expect(abs(MusicalNote(name: .E, octave: 2).frequency - 82.41) < 0.1)
        #expect(abs(MusicalNote(name: .C, octave: 4).frequency - 261.63) < 0.1)
        #expect(abs(MusicalNote(name: .A, octave: 4).frequency - 440.0) < 0.1)
    }

    // MARK: - Cents

    @Test("Adjacent semitones are 100 cents apart")
    func semitoneIsOneHundredCents() {
        MusicalNote.a4Frequency = 440
        defer { MusicalNote.a4Frequency = 440 }
        let a4 = MusicalNote(name: .A, octave: 4).frequency
        let aSharp4 = MusicalNote(name: .As, octave: 4).frequency
        #expect(abs(cents(aSharp4, from: a4) - 100.0) < 0.001)
    }

    @Test("An octave is 1200 cents")
    func octaveIsTwelveHundredCents() {
        MusicalNote.a4Frequency = 440
        defer { MusicalNote.a4Frequency = 440 }
        let a4 = MusicalNote(name: .A, octave: 4).frequency
        let a5 = MusicalNote(name: .A, octave: 5).frequency
        #expect(abs(cents(a5, from: a4) - 1200.0) < 0.001)
    }

    // MARK: - A4 recalibration

    @Test("Recalibrating A4 to 432 Hz shifts every note proportionally")
    func recalibrationShiftsAllNotes() {
        defer { MusicalNote.a4Frequency = 440 }

        MusicalNote.a4Frequency = 440
        let e2At440 = MusicalNote(name: .E, octave: 2).frequency

        MusicalNote.a4Frequency = 432
        #expect(abs(MusicalNote(name: .A, octave: 4).frequency - 432.0) < 0.0001)

        // Same note, lower reference → proportionally lower, same 432/440 ratio.
        let e2At432 = MusicalNote(name: .E, octave: 2).frequency
        #expect(abs(e2At432 / e2At440 - 432.0 / 440.0) < 0.0001)
    }

    // MARK: - Note naming

    @Test("There are twelve chromatic note names")
    func twelveNoteNames() {
        #expect(NoteName.allCases.count == 12)
    }

    @Test("Display names use sharps")
    func sharpDisplayNames() {
        #expect(NoteName.Cs.displayName == "C#")
        #expect(NoteName.A.displayName == "A")
        #expect(MusicalNote(name: .E, octave: 2).displayName == "E2")
    }

    // MARK: - Instrument presets

    @Test("Standard 6-string guitar is E2 A2 D3 G3 B3 E4")
    func standardGuitarTuning() {
        let g = InstrumentPresets.guitar6Standard
        #expect(g.strings.count == 6)
        let expected: [(NoteName, Int)] = [(.E, 2), (.A, 2), (.D, 3), (.G, 3), (.B, 3), (.E, 4)]
        for (string, exp) in zip(g.strings, expected) {
            #expect(string.note.name == exp.0)
            #expect(string.note.octave == exp.1)
        }
    }

    @Test("Ukulele uses reentrant high-G tuning")
    func ukuleleReentrant() {
        let uke = InstrumentPresets.ukuleleStandard
        #expect(uke.strings.count == 4)
        // String 1 (high G4) sits above string 2 (C4) — the reentrant hallmark.
        #expect(uke.strings[0].note.frequency > uke.strings[1].note.frequency)
    }

    @Test("Every preset has a unique id")
    func presetIdsAreUnique() {
        let ids = InstrumentPresets.all.map(\.id)
        #expect(Set(ids).count == ids.count)
    }

    @Test("Preset string counts match their instrument class")
    func presetStringCounts() {
        for preset in InstrumentPresets.all {
            #expect(preset.strings.count == preset.stringCount)
            #expect((4...7).contains(preset.strings.count))
        }
    }
}
