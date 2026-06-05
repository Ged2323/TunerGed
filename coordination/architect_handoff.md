# Architect Handoff — cleared 2026-06-02

## Done this session

- Committed stable pre-change snapshot (b4fc600) — good rollback point
- Softened EMA smoothing: in-tune alpha 0.5→0.18, ≥30¢ 0.5→0.35, 10-30¢ 0.3→0.22, <10¢ 0.22→0.15
- Further reduced in-tune alpha 0.18→0.10 (less snap on lock)
- Fixed bass 4-in-line headstock order: was E→G top-to-bottom, now G→E (G at top near scroll, E near nut)
- Tightened hysteresis exit: ±10¢ → ±5¢ (was holding green on audibly flat strings)
- Entry threshold unchanged at ±3¢ raw

## Backlog (next session)

1. **Remove debug print statements** — AudioEngine.swift + TunerViewModel.swift (line 78, 133 in TunerViewModel)
2. **D2/G2 harmonics** — ZenPTrack octave confusion on lower bass strings. Options: tighten outlier rejection, or accept limitation and recommend manual string selection
3. **Show octave in note label** — distinguish E2 from E4 in display
4. **Octave confusion on G2** — sometimes detects 164Hz (G3) instead of 98Hz fundamental
5. **App icon + name** — not done
6. **TestFlight / App Store** — not started
7. **Guitar 7-string low B** — verify detection works well
8. **A1 inconsistency** — bounces 55-63Hz (harmonic confusion), needs investigation
