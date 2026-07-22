# TunerGed

A real-time chromatic instrument tuner for iOS, built in SwiftUI. Captures live audio, extracts a fundamental frequency with FFT-based pitch tracking, and drives a responsive tuning needle with multi-stage smoothing so the display stays steady under noisy, transient input.

> Portfolio note: this repo is maintained as an architecture showcase — clean MVVM with `@Observable`, a testable DSP core isolated from UI, and no third-party dependency manager.

<p align="center">
  <img src="fastlane/screenshots/en-US/iPhone%2017%20Pro%20Max-01_Tuner.png" width="30%" alt="Tuner screen" />
  &nbsp;&nbsp;
  <img src="fastlane/screenshots/en-US/iPhone%2017%20Pro%20Max-02_Settings.png" width="30%" alt="Settings screen" />
</p>

---

## Features

- **Real-time pitch detection** from the device microphone (~2048-sample hops).
- **Auto and manual string modes** — lock to a target string, or let the tuner pick the nearest.
- **Chromatic mode** — tune any note, any instrument.
- **Instrument presets** (guitar, bass, ukulele, etc.) via a picker sheet.
- **Adjustable A4 reference** (e.g. 432 Hz ↔ 440 Hz).
- **Configurable needle feel** — attack window, response speed, and display deadband to trade latency for stability.
- **Haptic feedback** on reaching pitch.
- **Tip jar** via StoreKit 2 in-app purchases.

## Platform

| | |
|---|---|
| Min iOS | 17.0 |
| Language | Swift 5 |
| UI | SwiftUI |
| Audio / DSP | AVAudioEngine, Accelerate (vDSP) |
| Dependencies | None (no CocoaPods / SPM packages) |

---

## Architecture

MVVM. Views are dumb and render observable state; the view model owns tuning logic; audio capture and DSP are isolated behind their own types and never touch the UI. State propagates through Swift's `@Observable` macro (Observation framework), not `ObservableObject`.

```mermaid
flowchart TD
    subgraph UI["UI — SwiftUI Views"]
        CV[ContentView / TunerView]
        NV[NeedleView]
        SB[StringButtonView]
        HS[HeadstockView]
        Sheets[Picker / Settings / TipJar sheets]
    end

    subgraph State["State — @Observable"]
        VM[TunerViewModel<br/>note + cents math, smoothing, modes]
    end

    subgraph Audio["Audio capture — @Observable"]
        AE[AudioEngine<br/>AVAudioEngine tap, mono downmix,<br/>RMS gate, median filter]
    end

    subgraph DSP["DSP core — pure, testable"]
        PT[ZenPTrack<br/>Csound PTrack pitch tracker]
        FFT[ZenFFT<br/>radix FFT]
    end

    subgraph Domain["Domain models — pure"]
        TM[TunerModels<br/>NoteName, MusicalNote,<br/>Instrument presets, cents/freq math]
    end

    Mic((🎤 Mic)) --> AE
    AE --> PT
    PT --> FFT
    AE -- "detectedFrequency: Float?" --> VM
    VM --> TM
    VM --> UI
    VM --> NV
```

### Signal flow

1. **Capture** — `AudioEngine` installs an input tap on `AVAudioEngine` (2048-frame buffers), downmixes to mono with `vDSP_vadd`, and applies an **RMS gate** (`vDSP_rmsqv`) so silence produces no false pitch.
2. **Pitch tracking** — each frame feeds `ZenPTrack`, a Swift port of the Csound *PTrack* algorithm (FFT peak tracking via `ZenFFT`), yielding a raw fundamental + amplitude.
3. **Frame-level cleanup** — an amplitude/frequency gate rejects weak frames; a **5-frame median filter** plus an octave-jump reset (>100 cents) removes outliers before publishing `detectedFrequency`.
4. **Note + cents** — `TunerViewModel` maps the frequency to the nearest note (string or chromatic mode) and computes deviation in cents: `1200 · log2(freq / target)`.
5. **Display smoothing** — a multi-stage pipeline keeps the needle stable: attack-transient skip → EMA on cents → in-tune **hysteresis lock** → display deadband + EMA. Tunable via Settings.
6. **Render** — views read observable state; `NeedleView` maps cents to needle position.

### Project structure

```
TunerGed/
├── TunerGedApp.swift        App entry
├── ContentView.swift        Root composition
├── TunerView.swift          Main tuning screen
├── TunerViewModel.swift     @Observable — orchestration, note/cents math, smoothing
├── AudioEngine.swift        @Observable — capture, mono downmix, RMS gate, median filter
├── ZenPTrack.swift          DSP — Csound PTrack pitch tracker (third-party, MIT)
├── ZenFFT.swift             DSP — radix FFT (third-party, MIT)
├── TunerModels.swift        Domain — notes, instruments, cents/frequency math
├── NeedleView.swift         Needle rendering (cents → position)
├── HeadstockView.swift      Headstock + string layout
├── StringButtonView.swift   Per-string selector
├── InstrumentPickerSheet.swift
├── SettingsSheet.swift      A4, response speed, deadband, haptics
├── TipStore.swift           StoreKit 2 purchase logic
└── TipJarView.swift         Tip jar UI
```

### Design decisions

- **`@Observable` over `ObservableObject`** — finer-grained view updates and less boilerplate; the tuner republishes frequency many times per second, so avoiding needless view invalidation matters.
- **DSP isolated from UI** — `ZenPTrack`, `ZenFFT`, and the cents/frequency math in `TunerModels` are pure and dependency-free, so they can be unit-tested with synthetic input without a running audio session or a view hierarchy.
- **Smoothing is layered, not monolithic** — frame-level median (in `AudioEngine`) handles outliers; perceptual smoothing (in `TunerViewModel`) handles feel. Keeping them separate makes each tunable and testable in isolation.
- **No dependency manager** — the two third-party DSP files are vendored with attribution, keeping the repo buildable from a clean clone with zero setup.

---

## Testing

The DSP and note math are deliberately isolated for unit testing:

- **Note/cents math** (`TunerModels`) — frequency → nearest note, cents deviation, A4 recalibration (432 vs 440).
- **Pitch tracking** (`ZenPTrack` / `ZenFFT`) — feed a synthetic sine at a known frequency, assert the detected fundamental.

> Status: a `TunerGedTests` unit-test target covering these seams is in progress. The current UI-test files are Xcode template stubs.

---

## Build & Run

```bash
git clone <repo-url>
cd TunerGed
open TunerGed.xcodeproj
```

Select an iOS 17+ simulator or device and run. Pitch detection needs a real device (or a Mac with a working input) — the simulator has no live microphone input for tuning.

Launch argument `--disableAudio` skips audio-engine startup (used for UI snapshotting).

---

## Third-party attribution

Pitch tracking is adapted from **[ZenTuner](https://github.com/jpsim/ZenTuner)** by JP Simard (MIT License):

- `ZenPTrack.swift` — port of the Csound *PTrack* opcode (Victor Lazzarini, Miller Puckette; Aurelius Prochazka).
- `ZenFFT.swift` — FFT based on public-domain code by John Green, ported to Csound by Istvan Varga, to Swift by JP Simard.

See each file header for full license text.

## License

Application code © Gerard Grundy. Vendored DSP files retain their original MIT License (see headers above).
