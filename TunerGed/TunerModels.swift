import Foundation

// MARK: - Note Name

enum NoteName: Int, CaseIterable {
    case C = 0, Cs, D, Ds, E, F, Fs, G, Gs, A, As, B

    var displayName: String {
        switch self {
        case .C:  return "C"
        case .Cs: return "C#"
        case .D:  return "D"
        case .Ds: return "D#"
        case .E:  return "E"
        case .F:  return "F"
        case .Fs: return "F#"
        case .G:  return "G"
        case .Gs: return "G#"
        case .A:  return "A"
        case .As: return "A#"
        case .B:  return "B"
        }
    }
}

// MARK: - Musical Note

struct MusicalNote: Equatable {
    let name: NoteName
    let octave: Int

    // A4 = 440 Hz, 12-TET
    var frequency: Double {
        let absoluteSemitone = octave * 12 + name.rawValue
        return 440.0 * pow(2.0, Double(absoluteSemitone - 57) / 12.0)
    }

    var displayName: String { "\(name.displayName)\(octave)" }
}

// MARK: - Guitar String

struct GuitarString: Identifiable {
    let id: Int  // 1-based, 1 = lowest (thickest)
    let note: MusicalNote

    var label: String { note.name.displayName }
    var targetFrequency: Double { note.frequency }
}

// MARK: - Headstock Layout

enum HeadstockLayout {
    case threeAndThree
    case sixInLine
    case sevenInLine
    case fourInLine
    case fourAndOne
    case twoAndTwo
}

// MARK: - Instrument

struct Instrument: Identifiable {
    let id: String
    let name: String
    let headstockLayout: HeadstockLayout
    let strings: [GuitarString]

    var stringCount: Int { strings.count }
}

// MARK: - Built-in Presets

enum InstrumentPresets {
    static let guitar6Standard = Instrument(
        id: "guitar6_standard",
        name: "Guitar 6-string",
        headstockLayout: .threeAndThree,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .E, octave: 2)),  // E2 82.41 Hz
            GuitarString(id: 2, note: MusicalNote(name: .A, octave: 2)),  // A2 110 Hz
            GuitarString(id: 3, note: MusicalNote(name: .D, octave: 3)),  // D3 146.83 Hz
            GuitarString(id: 4, note: MusicalNote(name: .G, octave: 3)),  // G3 196 Hz
            GuitarString(id: 5, note: MusicalNote(name: .B, octave: 3)),  // B3 246.94 Hz
            GuitarString(id: 6, note: MusicalNote(name: .E, octave: 4)),  // E4 329.63 Hz
        ]
    )

    static let guitar7Standard = Instrument(
        id: "guitar7_standard",
        name: "Guitar 7-string",
        headstockLayout: .sevenInLine,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .B, octave: 0)),  // B0 30.87 Hz
            GuitarString(id: 2, note: MusicalNote(name: .E, octave: 2)),  // E2 82.41 Hz
            GuitarString(id: 3, note: MusicalNote(name: .A, octave: 2)),  // A2 110 Hz
            GuitarString(id: 4, note: MusicalNote(name: .D, octave: 3)),  // D3 146.83 Hz
            GuitarString(id: 5, note: MusicalNote(name: .G, octave: 3)),  // G3 196 Hz
            GuitarString(id: 6, note: MusicalNote(name: .B, octave: 3)),  // B3 246.94 Hz
            GuitarString(id: 7, note: MusicalNote(name: .E, octave: 4)),  // E4 329.63 Hz
        ]
    )

    static let bass4Standard = Instrument(
        id: "bass4_standard",
        name: "Bass 4-string",
        headstockLayout: .fourInLine,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .E, octave: 1)),
            GuitarString(id: 2, note: MusicalNote(name: .A, octave: 1)),
            GuitarString(id: 3, note: MusicalNote(name: .D, octave: 2)),
            GuitarString(id: 4, note: MusicalNote(name: .G, octave: 2)),
        ]
    )

    static let bass4Standard2x2 = Instrument(
        id: "bass4_standard_2x2",
        name: "Bass 4-string 2x2",
        headstockLayout: .twoAndTwo,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .E, octave: 1)),
            GuitarString(id: 2, note: MusicalNote(name: .A, octave: 1)),
            GuitarString(id: 3, note: MusicalNote(name: .D, octave: 2)),
            GuitarString(id: 4, note: MusicalNote(name: .G, octave: 2)),
        ]
    )

    static let bass5Standard = Instrument(
        id: "bass5_standard",
        name: "Bass 5-string",
        headstockLayout: .fourAndOne,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .B, octave: 0)),
            GuitarString(id: 2, note: MusicalNote(name: .E, octave: 1)),
            GuitarString(id: 3, note: MusicalNote(name: .A, octave: 1)),
            GuitarString(id: 4, note: MusicalNote(name: .D, octave: 2)),
            GuitarString(id: 5, note: MusicalNote(name: .G, octave: 2)),
        ]
    )

    static let ukuleleStandard = Instrument(
        id: "ukulele_standard",
        name: "Ukulele",
        headstockLayout: .fourInLine,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .G, octave: 4)),
            GuitarString(id: 2, note: MusicalNote(name: .C, octave: 4)),
            GuitarString(id: 3, note: MusicalNote(name: .E, octave: 4)),
            GuitarString(id: 4, note: MusicalNote(name: .A, octave: 4)),
        ]
    )

    static let all: [Instrument] = [guitar6Standard, guitar7Standard, bass4Standard, bass4Standard2x2, bass5Standard, ukuleleStandard]
}
