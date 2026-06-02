import Foundation
import Accelerate

struct PitchDetector {
    let sampleRate: Float
    let threshold: Float   // YIN CMNDF threshold — 0.15 is standard recommendation
    let minFreq: Float     // constrains tau search range (avoids harmonic errors)
    let maxFreq: Float
    let confidenceLimit: Float  // reject if best CMNDF dip exceeds this

    init(sampleRate: Float = 44100,
         threshold: Float = 0.15,
         minFreq: Float = 60,
         maxFreq: Float = 1400,
         confidenceLimit: Float = 0.35) {
        self.sampleRate = sampleRate
        self.threshold = threshold
        self.minFreq = minFreq
        self.maxFreq = maxFreq
        self.confidenceLimit = confidenceLimit
    }

    /// Returns fundamental frequency in Hz, or nil if no clear pitch.
    func detect(buffer: [Float]) -> Float? {
        let n = buffer.count
        let halfN = n / 2
        guard halfN > 1 else { return nil }

        // Tau search bounds derived from frequency range
        let tauMin = max(2, Int(sampleRate / maxFreq))
        let tauMax = min(halfN - 1, Int(sampleRate / minFreq))
        guard tauMin < tauMax else { return nil }

        // Step 1 — difference function over constrained tau range
        var diff = [Float](repeating: 0, count: tauMax + 1)
        for tau in tauMin...tauMax {
            var delta = [Float](repeating: 0, count: halfN)
            vDSP_vsub(buffer, 1, Array(buffer[tau...]), 1, &delta, 1, vDSP_Length(halfN))
            var sum: Float = 0
            vDSP_svesq(delta, 1, &sum, vDSP_Length(halfN))
            diff[tau] = sum
        }

        // Step 2 — cumulative mean normalized difference (CMNDF)
        // Compute from tau=1 to tauMax for correct normalization
        var cmndf = [Float](repeating: 1, count: tauMax + 1)
        var runningSum: Float = 0
        for tau in 1...tauMax {
            let d = tau >= tauMin ? diff[tau] : 0
            runningSum += d
            cmndf[tau] = runningSum > 0 ? d * Float(tau) / runningSum : 1
        }

        // Step 3 — find first local minimum below threshold in search range
        var bestTau = -1
        var bestVal: Float = 1
        var tau = tauMin
        while tau <= tauMax {
            if cmndf[tau] < threshold {
                // descend to local minimum
                while tau + 1 <= tauMax, cmndf[tau + 1] < cmndf[tau] { tau += 1 }
                if cmndf[tau] < bestVal {
                    bestVal = cmndf[tau]
                    bestTau = tau
                }
                break
            }
            tau += 1
        }

        // Fallback: no dip below threshold — pick global minimum if confident enough
        if bestTau == -1 {
            var minVal: Float = 1
            var minTau = tauMin
            for t in tauMin...tauMax {
                if cmndf[t] < minVal { minVal = cmndf[t]; minTau = t }
            }
            guard minVal < confidenceLimit else { return nil }
            bestTau = minTau
            bestVal = minVal
        }

        guard bestTau > 0, bestVal < confidenceLimit else { return nil }

        // Step 4 — parabolic interpolation for sub-sample accuracy
        let refinedTau: Float
        if bestTau > tauMin, bestTau < tauMax {
            let s0 = cmndf[bestTau - 1], s1 = cmndf[bestTau], s2 = cmndf[bestTau + 1]
            let denom = s0 - 2 * s1 + s2
            refinedTau = denom != 0 ? Float(bestTau) + (s0 - s2) / (2 * denom) : Float(bestTau)
        } else {
            refinedTau = Float(bestTau)
        }

        guard refinedTau > 0 else { return nil }
        return sampleRate / refinedTau
    }
}
