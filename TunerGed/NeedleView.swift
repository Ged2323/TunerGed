import SwiftUI

struct NeedleView: View {
    let centsDeviation: Double
    let detectedNote: MusicalNote?
    let detectedFrequency: Float?
    let targetFrequency: Double
    let pitchHistory: [Double]
    let isActive: Bool
    let isInTune: Bool

    private let circleSize: CGFloat = 36

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let centerX = w / 2
            let travelX = w / 2 - circleSize / 2 - 8
            let ballX = isActive
                ? centerX + CGFloat(centsDeviation / 50.0) * travelX
                : centerX

            ZStack {
                gridLines(width: w, height: h)

                // Center vertical reference line
                Rectangle()
                    .fill(Color(white: 0.35))
                    .frame(width: 1, height: h)
                    .position(x: centerX, y: h / 2)

                // Note name + Hz — static top center
                VStack(spacing: 2) {
                    if isActive, let note = detectedNote {
                        Text(note.name.displayName)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(Color.white)
                        if let freq = detectedFrequency {
                            Text(String(format: "%.1f Hz", freq))
                                .font(.system(size: 11).monospacedDigit())
                                .foregroundStyle(Color(white: 0.55))
                        }
                    }
                }
                .frame(width: w)
                .position(x: centerX, y: h * 0.08)

                // Vertical pitch trail (below ball)
                pitchTrail(width: w, height: h, travelX: travelX)

                // Indicator circle
                Circle()
                    .fill(Color(white: 0.13))
                    .frame(width: circleSize, height: circleSize)
                    .overlay(Circle().stroke(indicatorColor, lineWidth: isActive ? 2.5 : 1.5))
                    .shadow(color: isActive ? indicatorColor.opacity(0.5) : .clear, radius: 10)
                    .overlay(
                        Group {
                            if isActive {
                                if isInTune {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(indicatorColor)
                                } else {
                                    Text(centsLabel)
                                        .font(.system(size: 15, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(indicatorColor)
                                }
                            } else {
                                Image(systemName: "waveform")
                                    .font(.system(size: 16))
                                    .foregroundStyle(Color(white: 0.4))
                            }
                        }
                    )
                    .position(x: ballX, y: h * 0.38)
                    .animation(.spring(response: 0.2, dampingFraction: 0.8), value: ballX)

                // Flat / sharp labels
                Text("b")
                    .font(.system(size: 18, weight: .light))
                    .foregroundStyle(Color(white: 0.4))
                    .position(x: 18, y: h * 0.38)
                Text("#")
                    .font(.system(size: 18, weight: .light))
                    .foregroundStyle(Color(white: 0.4))
                    .position(x: w - 18, y: h * 0.38)
            }
            .clipped()
        }
    }

    // MARK: - Helpers

    private var centsLabel: String {
        let v = Int(centsDeviation.rounded())
        return v == 0 ? "0" : (v > 0 ? "+\(v)" : "\(v)")
    }

    private var indicatorColor: Color {
        if isInTune { return Color(red: 0.2, green: 0.85, blue: 0.4) }
        let a = abs(centsDeviation)
        if a < 5  { return Color(red: 0.2, green: 0.85, blue: 0.4) }
        if a < 15 { return Color(red: 1.0, green: 0.8,  blue: 0.0) }
        return Color(red: 1.0, green: 0.3, blue: 0.3)
    }

    @ViewBuilder
    private func gridLines(width: CGFloat, height: CGFloat) -> some View {
        Canvas { ctx, size in
            let cols = 12
            let rows = 8
            let colSpacing = size.width / CGFloat(cols)
            let rowSpacing = size.height / CGFloat(rows)
            var path = Path()
            for i in 0...cols {
                let x = CGFloat(i) * colSpacing
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
            }
            for j in 0...rows {
                let y = CGFloat(j) * rowSpacing
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
            }
            ctx.stroke(path, with: .color(Color(white: 1, opacity: 0.06)), lineWidth: 1)
        }
    }

    // Vertical trail: X = cents, Y = time (newest at top, oldest at bottom)
    @ViewBuilder
    private func pitchTrail(width: CGFloat, height: CGFloat, travelX: CGFloat) -> some View {
        let centerX = width / 2
        // trail starts just below ball bottom (ball center h*0.38, radius circleSize/2)
        let trailTop: CGFloat    = height * 0.38 + circleSize / 2 + 4
        let trailBottom: CGFloat = height * 0.97

        Canvas { ctx, size in
            guard pitchHistory.count > 1 else { return }

            let count = pitchHistory.count

            // newest = pitchHistory.last → trailTop
            // oldest = pitchHistory[0]  → trailBottom
            func yFor(index: Int) -> CGFloat {
                let t = CGFloat(count - 1 - index) / CGFloat(count - 1)  // 0=newest, 1=oldest
                return trailTop + t * (trailBottom - trailTop)
            }

            func xFor(cents: Double) -> CGFloat {
                centerX + CGFloat(cents / 50.0) * travelX
            }

            // Connected line (drawn oldest→newest = bottom→top)
            var linePath = Path()
            for i in 0..<count {
                let pt = CGPoint(x: xFor(cents: pitchHistory[i]), y: yFor(index: i))
                if i == 0 { linePath.move(to: pt) } else { linePath.addLine(to: pt) }
            }
            ctx.stroke(linePath,
                       with: .color(Color(red: 0.2, green: 0.85, blue: 0.4, opacity: 0.3)),
                       lineWidth: 1.5)

            // Dots colored by deviation, fading with age
            for i in 0..<count {
                let isNewest = i == count - 1
                let cents = pitchHistory[i]
                let y = yFor(index: i)
                let x = xFor(cents: cents)
                // newest dot skipped (ball shows it)
                if isNewest { continue }
                let freshness = CGFloat(i) / CGFloat(count - 1)   // 0=oldest, 1=newest
                let opacity = Double(freshness) * 0.7 + 0.08
                let dotSize: CGFloat = 3 + freshness * 2          // newer = slightly bigger
                let a = abs(cents)
                let color: Color = a < 5
                    ? Color(red: 0.2, green: 0.85, blue: 0.4, opacity: opacity)
                    : a < 15
                    ? Color(red: 1.0, green: 0.8,  blue: 0.0, opacity: opacity)
                    : Color(red: 1.0, green: 0.3,  blue: 0.3, opacity: opacity)
                ctx.fill(Path(ellipseIn: CGRect(x: x - dotSize / 2, y: y - dotSize / 2,
                                               width: dotSize, height: dotSize)),
                         with: .color(color))
            }
        }
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
