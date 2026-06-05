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

    static var a4Frequency: Double = 440.0

    var frequency: Double {
        let absoluteSemitone = octave * 12 + name.rawValue
        return MusicalNote.a4Frequency * pow(2.0, Double(absoluteSemitone - 57) / 12.0)
    }

    var displayName: String { "\(name.displayName)\(octave)" }
}

// MARK: - Guitar String

struct GuitarString: Identifiable {
    let id: Int  // 1-based, 1 = lowest (thickest)
    let note: MusicalNote

    var label: String { note.displayName }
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
    let tuningName: String
    let headstockLayout: HeadstockLayout
    let strings: [GuitarString]

    var stringCount: Int { strings.count }
}

// MARK: - Built-in Presets

enum InstrumentPresets {

    // MARK: - Guitar Standard

    static let guitar6Standard = Instrument(
        id: "guitar6_standard",
        name: "Guitar 6-string",
        tuningName: "Standard",
        headstockLayout: .threeAndThree,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .E, octave: 2)),
            GuitarString(id: 2, note: MusicalNote(name: .A, octave: 2)),
            GuitarString(id: 3, note: MusicalNote(name: .D, octave: 3)),
            GuitarString(id: 4, note: MusicalNote(name: .G, octave: 3)),
            GuitarString(id: 5, note: MusicalNote(name: .B, octave: 3)),
            GuitarString(id: 6, note: MusicalNote(name: .E, octave: 4)),
        ]
    )

    static let guitar7Standard = Instrument(
        id: "guitar7_standard",
        name: "Guitar 7-string",
        tuningName: "Standard",
        headstockLayout: .sevenInLine,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .B, octave: 0)),
            GuitarString(id: 2, note: MusicalNote(name: .E, octave: 2)),
            GuitarString(id: 3, note: MusicalNote(name: .A, octave: 2)),
            GuitarString(id: 4, note: MusicalNote(name: .D, octave: 3)),
            GuitarString(id: 5, note: MusicalNote(name: .G, octave: 3)),
            GuitarString(id: 6, note: MusicalNote(name: .B, octave: 3)),
            GuitarString(id: 7, note: MusicalNote(name: .E, octave: 4)),
        ]
    )

    // MARK: - Guitar Alternate Tunings

    static let guitarDropD = Instrument(
        id: "guitar6_drop_d",
        name: "Guitar 6-string",
        tuningName: "Drop D",
        headstockLayout: .threeAndThree,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .D, octave: 2)),
            GuitarString(id: 2, note: MusicalNote(name: .A, octave: 2)),
            GuitarString(id: 3, note: MusicalNote(name: .D, octave: 3)),
            GuitarString(id: 4, note: MusicalNote(name: .G, octave: 3)),
            GuitarString(id: 5, note: MusicalNote(name: .B, octave: 3)),
            GuitarString(id: 6, note: MusicalNote(name: .E, octave: 4)),
        ]
    )

    static let guitarEbStandard = Instrument(
        id: "guitar6_eb_standard",
        name: "Guitar 6-string",
        tuningName: "Eb Standard",
        headstockLayout: .threeAndThree,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .Ds, octave: 2)),
            GuitarString(id: 2, note: MusicalNote(name: .Gs, octave: 2)),
            GuitarString(id: 3, note: MusicalNote(name: .Cs, octave: 3)),
            GuitarString(id: 4, note: MusicalNote(name: .Fs, octave: 3)),
            GuitarString(id: 5, note: MusicalNote(name: .As, octave: 3)),
            GuitarString(id: 6, note: MusicalNote(name: .Ds, octave: 4)),
        ]
    )

    static let guitarDStandard = Instrument(
        id: "guitar6_d_standard",
        name: "Guitar 6-string",
        tuningName: "D Standard",
        headstockLayout: .threeAndThree,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .D, octave: 2)),
            GuitarString(id: 2, note: MusicalNote(name: .G, octave: 2)),
            GuitarString(id: 3, note: MusicalNote(name: .C, octave: 3)),
            GuitarString(id: 4, note: MusicalNote(name: .F, octave: 3)),
            GuitarString(id: 5, note: MusicalNote(name: .A, octave: 3)),
            GuitarString(id: 6, note: MusicalNote(name: .D, octave: 4)),
        ]
    )

    static let guitarOpenG = Instrument(
        id: "guitar6_open_g",
        name: "Guitar 6-string",
        tuningName: "Open G",
        headstockLayout: .threeAndThree,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .D, octave: 2)),
            GuitarString(id: 2, note: MusicalNote(name: .G, octave: 2)),
            GuitarString(id: 3, note: MusicalNote(name: .D, octave: 3)),
            GuitarString(id: 4, note: MusicalNote(name: .G, octave: 3)),
            GuitarString(id: 5, note: MusicalNote(name: .B, octave: 3)),
            GuitarString(id: 6, note: MusicalNote(name: .D, octave: 4)),
        ]
    )

    static let guitarOpenD = Instrument(
        id: "guitar6_open_d",
        name: "Guitar 6-string",
        tuningName: "Open D",
        headstockLayout: .threeAndThree,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .D, octave: 2)),
            GuitarString(id: 2, note: MusicalNote(name: .A, octave: 2)),
            GuitarString(id: 3, note: MusicalNote(name: .D, octave: 3)),
            GuitarString(id: 4, note: MusicalNote(name: .Fs, octave: 3)),
            GuitarString(id: 5, note: MusicalNote(name: .A, octave: 3)),
            GuitarString(id: 6, note: MusicalNote(name: .D, octave: 4)),
        ]
    )

    static let guitarDADGAD = Instrument(
        id: "guitar6_dadgad",
        name: "Guitar 6-string",
        tuningName: "DADGAD",
        headstockLayout: .threeAndThree,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .D, octave: 2)),
            GuitarString(id: 2, note: MusicalNote(name: .A, octave: 2)),
            GuitarString(id: 3, note: MusicalNote(name: .D, octave: 3)),
            GuitarString(id: 4, note: MusicalNote(name: .G, octave: 3)),
            GuitarString(id: 5, note: MusicalNote(name: .A, octave: 3)),
            GuitarString(id: 6, note: MusicalNote(name: .D, octave: 4)),
        ]
    )

    static let guitarOpenE = Instrument(
        id: "guitar6_open_e",
        name: "Guitar 6-string",
        tuningName: "Open E",
        headstockLayout: .threeAndThree,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .E, octave: 2)),
            GuitarString(id: 2, note: MusicalNote(name: .B, octave: 2)),
            GuitarString(id: 3, note: MusicalNote(name: .E, octave: 3)),
            GuitarString(id: 4, note: MusicalNote(name: .Gs, octave: 3)),
            GuitarString(id: 5, note: MusicalNote(name: .B, octave: 3)),
            GuitarString(id: 6, note: MusicalNote(name: .E, octave: 4)),
        ]
    )

    // MARK: - Bass

    static let bass4Standard = Instrument(
        id: "bass4_standard",
        name: "Bass 4-string",
        tuningName: "Standard",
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
        tuningName: "Standard",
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
        tuningName: "Standard",
        headstockLayout: .fourAndOne,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .B, octave: 0)),
            GuitarString(id: 2, note: MusicalNote(name: .E, octave: 1)),
            GuitarString(id: 3, note: MusicalNote(name: .A, octave: 1)),
            GuitarString(id: 4, note: MusicalNote(name: .D, octave: 2)),
            GuitarString(id: 5, note: MusicalNote(name: .G, octave: 2)),
        ]
    )

    static let bass4DropD = Instrument(
        id: "bass4_drop_d",
        name: "Bass 4-string",
        tuningName: "Drop D",
        headstockLayout: .fourInLine,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .D, octave: 1)),
            GuitarString(id: 2, note: MusicalNote(name: .A, octave: 1)),
            GuitarString(id: 3, note: MusicalNote(name: .D, octave: 2)),
            GuitarString(id: 4, note: MusicalNote(name: .G, octave: 2)),
        ]
    )

    static let bass5DropA = Instrument(
        id: "bass5_drop_a",
        name: "Bass 5-string",
        tuningName: "Drop A",
        headstockLayout: .fourAndOne,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .A, octave: 0)),
            GuitarString(id: 2, note: MusicalNote(name: .E, octave: 1)),
            GuitarString(id: 3, note: MusicalNote(name: .A, octave: 1)),
            GuitarString(id: 4, note: MusicalNote(name: .D, octave: 2)),
            GuitarString(id: 5, note: MusicalNote(name: .G, octave: 2)),
        ]
    )

    // MARK: - Ukulele

    static let ukuleleStandard = Instrument(
        id: "ukulele_standard",
        name: "Ukulele",
        tuningName: "Standard",
        headstockLayout: .fourInLine,
        strings: [
            GuitarString(id: 1, note: MusicalNote(name: .G, octave: 4)),
            GuitarString(id: 2, note: MusicalNote(name: .C, octave: 4)),
            GuitarString(id: 3, note: MusicalNote(name: .E, octave: 4)),
            GuitarString(id: 4, note: MusicalNote(name: .A, octave: 4)),
        ]
    )

    // MARK: - All presets (ordered for picker display)

    static let all: [Instrument] = [
        // Guitar standard + alternates
        guitar6Standard, guitarDropD, guitarEbStandard, guitarDStandard,
        guitarOpenG, guitarOpenD, guitarDADGAD, guitarOpenE,
        guitar7Standard,
        // Bass
        bass4Standard, bass4Standard2x2, bass4DropD,
        bass5Standard, bass5DropA,
        // Ukulele
        ukuleleStandard
    ]
}
