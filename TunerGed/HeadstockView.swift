import SwiftUI

struct HeadstockView: View {
    let instrument: Instrument
    let selectedStringIndex: Int
    let tunedStringIndices: Set<Int>
    let onStringTap: (Int) -> Void

    var body: some View {
        GeometryReader { geo in
            switch instrument.headstockLayout {
            case .threeAndThree:
                threeAndThreeLayout(size: geo.size)
            case .sixInLine:
                sixInLineLayout(size: geo.size)
            case .sevenInLine:
                sevenInLineLayout(size: geo.size)
            case .fourInLine:
                fourInLineLayout(size: geo.size)
            case .fourAndOne:
                fourAndOneLayout(size: geo.size)
            case .twoAndTwo:
                twoAndTwoLayout(size: geo.size)
            }
        }
    }

    // MARK: - 3+3

    private func threeAndThreeLayout(size: CGSize) -> some View {
        // Left column shows strings 2,1,0 (D,A,E) top→bottom
        // Right column shows strings 3,4,5 (G,B,E) top→bottom
        let allStrings = instrument.strings
        let leftIndices  = [2, 1, 0]   // global indices into instrument.strings
        let rightIndices = [3, 4, 5]

        let hw: CGFloat = size.width * 0.46
        let hh: CGFloat = size.height * 0.88
        let hx: CGFloat = (size.width - hw) / 2
        let hy: CGFloat = (size.height - hh) / 2
        let yFracs: [CGFloat] = [0.18, 0.48, 0.78]
        let btnR: CGFloat = 26  // half button size

        return ZStack {
            // Headstock body
            HeadstockBodyShape()
                .fill(LinearGradient(
                    colors: [Color(red: 0.52, green: 0.32, blue: 0.14),
                             Color(red: 0.38, green: 0.22, blue: 0.08)],
                    startPoint: .leading, endPoint: .trailing
                ))
                .frame(width: hw, height: hh)
                .overlay(HeadstockBodyShape().stroke(Color(white: 0.55), lineWidth: 1.5))
                .position(x: size.width / 2, y: size.height / 2)

            // Tuning pegs (cosmetic)
            ForEach(0..<3, id: \.self) { i in
                let y = hy + hh * yFracs[i]
                pegDot().position(x: hx + 7, y: y)
                pegDot().position(x: hx + hw - 7, y: y)
            }

            // Nut bar
            Rectangle()
                .fill(Color(white: 0.85))
                .frame(width: hw, height: 5)
                .position(x: size.width / 2, y: hy + hh + 2.5)

            // Left string buttons
            ForEach(0..<leftIndices.count, id: \.self) { col in
                let globalIdx = leftIndices[col]
                let str = allStrings[globalIdx]
                let y = hy + hh * yFracs[col]
                StringButtonView(
                    string: str,
                    isSelected: selectedStringIndex == globalIdx,
                    isTuned: tunedStringIndices.contains(globalIdx),
                    onTap: { onStringTap(globalIdx) }
                )
                .position(x: hx - btnR - 4, y: y)
            }

            // Right string buttons
            ForEach(0..<rightIndices.count, id: \.self) { col in
                let globalIdx = rightIndices[col]
                let str = allStrings[globalIdx]
                let y = hy + hh * yFracs[col]
                StringButtonView(
                    string: str,
                    isSelected: selectedStringIndex == globalIdx,
                    isTuned: tunedStringIndices.contains(globalIdx),
                    onTap: { onStringTap(globalIdx) }
                )
                .position(x: hx + hw + btnR + 4, y: y)
            }
        }
    }

    // MARK: - 6-in-line

    private func sixInLineLayout(size: CGSize) -> some View {
        let strings = instrument.strings
        let hw: CGFloat = size.width * 0.35
        let hh: CGFloat = size.height * 0.88
        let cx: CGFloat = size.width / 2
        let cy: CGFloat = size.height / 2
        let btnX: CGFloat = cx - hw / 2 - 34
        let topY: CGFloat = cy - hh * 0.38
        let spacing: CGFloat = strings.count > 1 ? hh * 0.76 / CGFloat(strings.count - 1) : 0

        return ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(red: 0.45, green: 0.28, blue: 0.12))
                .frame(width: hw, height: hh)
                .position(x: cx, y: cy)

            ForEach(0..<strings.count, id: \.self) { idx in
                StringButtonView(
                    string: strings[idx],
                    isSelected: selectedStringIndex == idx,
                    isTuned: tunedStringIndices.contains(idx),
                    onTap: { onStringTap(idx) }
                )
                .position(x: btnX, y: topY + CGFloat(idx) * spacing)
            }
        }
    }

    // MARK: - 7-in-line (reversed)

    private func sevenInLineLayout(size: CGSize) -> some View {
        let strings = instrument.strings
        let hw: CGFloat = size.width * 0.35
        let hh: CGFloat = size.height * 0.88
        let cx: CGFloat = size.width / 2
        let cy: CGFloat = size.height / 2
        let btnX: CGFloat = cx - hw / 2 - 34
        let topY: CGFloat = cy - hh * 0.38
        let spacing: CGFloat = strings.count > 1 ? hh * 0.76 / CGFloat(strings.count - 1) : 0

        return ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(red: 0.45, green: 0.28, blue: 0.12))
                .frame(width: hw, height: hh)
                .position(x: cx, y: cy)

            ForEach(0..<strings.count, id: \.self) { position in
                let idx = strings.count - 1 - position
                StringButtonView(
                    string: strings[idx],
                    isSelected: selectedStringIndex == idx,
                    isTuned: tunedStringIndices.contains(idx),
                    onTap: { onStringTap(idx) }
                )
                .position(x: btnX, y: topY + CGFloat(position) * spacing)
            }
        }
    }

    // MARK: - 4-in-line (linear)

    private func fourInLineLayout(size: CGSize) -> some View {
        let strings = instrument.strings
        let hw: CGFloat = size.width * 0.35
        let hh: CGFloat = size.height * 0.80
        let cx: CGFloat = size.width / 2
        let cy: CGFloat = size.height / 2
        let btnX: CGFloat = cx - hw / 2 - 34
        let topY: CGFloat = cy - hh * 0.35
        let spacing: CGFloat = strings.count > 1 ? hh * 0.70 / CGFloat(strings.count - 1) : 0

        return ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(red: 0.45, green: 0.28, blue: 0.12))
                .frame(width: hw, height: hh)
                .position(x: cx, y: cy)

            ForEach(0..<strings.count, id: \.self) { position in
                let idx = strings.count - 1 - position
                StringButtonView(
                    string: strings[idx],
                    isSelected: selectedStringIndex == idx,
                    isTuned: tunedStringIndices.contains(idx),
                    onTap: { onStringTap(idx) }
                )
                .position(x: btnX, y: topY + CGFloat(position) * spacing)
            }
        }
    }

    // MARK: - 4+1 (5-string bass)

    private func fourAndOneLayout(size: CGSize) -> some View {
        let allStrings = instrument.strings
        let leftIndices = [3, 2, 1, 0]    // D2, A1, E1, B0 (top to bottom)
        let gIndex = 4                     // G2

        let hw: CGFloat = size.width * 0.50
        let hh: CGFloat = size.height * 0.85
        let hx: CGFloat = (size.width - hw) / 2
        let hy: CGFloat = (size.height - hh) / 2
        let yFracs: [CGFloat] = [0.15, 0.42, 0.68, 0.92]
        let btnR: CGFloat = 26

        return ZStack {
            // Headstock body
            HeadstockBodyShape()
                .fill(LinearGradient(
                    colors: [Color(red: 0.52, green: 0.32, blue: 0.14),
                             Color(red: 0.38, green: 0.22, blue: 0.08)],
                    startPoint: .leading, endPoint: .trailing
                ))
                .frame(width: hw, height: hh)
                .overlay(HeadstockBodyShape().stroke(Color(white: 0.55), lineWidth: 1.5))
                .position(x: size.width / 2, y: size.height / 2)

            // Tuning pegs (cosmetic)
            ForEach(0..<4, id: \.self) { i in
                let y = hy + hh * yFracs[i]
                pegDot().position(x: hx + 7, y: y)
            }
            pegDot().position(x: size.width - hx - 7, y: hy + hh * 0.50)

            // Nut bar
            Rectangle()
                .fill(Color(white: 0.85))
                .frame(width: hw, height: 5)
                .position(x: size.width / 2, y: hy + hh + 2.5)

            // Left column (B, E, A, D)
            ForEach(0..<leftIndices.count, id: \.self) { col in
                let globalIdx = leftIndices[col]
                let str = allStrings[globalIdx]
                let y = hy + hh * yFracs[col]
                StringButtonView(
                    string: str,
                    isSelected: selectedStringIndex == globalIdx,
                    isTuned: tunedStringIndices.contains(globalIdx),
                    onTap: { onStringTap(globalIdx) }
                )
                .position(x: hx - btnR - 4, y: y)
            }

            // Right column (G)
            let gStr = allStrings[gIndex]
            StringButtonView(
                string: gStr,
                isSelected: selectedStringIndex == gIndex,
                isTuned: tunedStringIndices.contains(gIndex),
                onTap: { onStringTap(gIndex) }
            )
            .position(x: size.width - hx + btnR + 4, y: hy + hh * 0.50)
        }
    }

    // MARK: - 2+2 (bass 4-string variant)

    private func twoAndTwoLayout(size: CGSize) -> some View {
        let allStrings = instrument.strings
        let leftIndices = [1, 0]          // A, E (top to bottom)
        let rightIndices = [2, 3]         // D, G (top to bottom)

        let hw: CGFloat = size.width * 0.46
        let hh: CGFloat = size.height * 0.88
        let hx: CGFloat = (size.width - hw) / 2
        let hy: CGFloat = (size.height - hh) / 2
        let yFracs: [CGFloat] = [0.35, 0.75]
        let btnR: CGFloat = 26

        return ZStack {
            // Headstock body
            HeadstockBodyShape()
                .fill(LinearGradient(
                    colors: [Color(red: 0.52, green: 0.32, blue: 0.14),
                             Color(red: 0.38, green: 0.22, blue: 0.08)],
                    startPoint: .leading, endPoint: .trailing
                ))
                .frame(width: hw, height: hh)
                .overlay(HeadstockBodyShape().stroke(Color(white: 0.55), lineWidth: 1.5))
                .position(x: size.width / 2, y: size.height / 2)

            // Tuning pegs (cosmetic)
            ForEach(0..<2, id: \.self) { i in
                let y = hy + hh * yFracs[i]
                pegDot().position(x: hx + 7, y: y)
                pegDot().position(x: hx + hw - 7, y: y)
            }

            // Nut bar
            Rectangle()
                .fill(Color(white: 0.85))
                .frame(width: hw, height: 5)
                .position(x: size.width / 2, y: hy + hh + 2.5)

            // Left column (A, E)
            ForEach(0..<leftIndices.count, id: \.self) { col in
                let globalIdx = leftIndices[col]
                let str = allStrings[globalIdx]
                let y = hy + hh * yFracs[col]
                StringButtonView(
                    string: str,
                    isSelected: selectedStringIndex == globalIdx,
                    isTuned: tunedStringIndices.contains(globalIdx),
                    onTap: { onStringTap(globalIdx) }
                )
                .position(x: hx - btnR - 4, y: y)
            }

            // Right column (D, G)
            ForEach(0..<rightIndices.count, id: \.self) { col in
                let globalIdx = rightIndices[col]
                let str = allStrings[globalIdx]
                let y = hy + hh * yFracs[col]
                StringButtonView(
                    string: str,
                    isSelected: selectedStringIndex == globalIdx,
                    isTuned: tunedStringIndices.contains(globalIdx),
                    onTap: { onStringTap(globalIdx) }
                )
                .position(x: hx + hw + btnR + 4, y: y)
            }
        }
    }

    // MARK: - Sub-views

    private func pegDot() -> some View {
        ZStack {
            Circle().fill(Color(white: 0.75)).frame(width: 16, height: 16)
            Circle().fill(Color(white: 0.45)).frame(width: 7, height: 7)
        }
    }
}

struct HeadstockBodyShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        let r: CGFloat = 14

        p.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.minY + r),
                 radius: r, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - h * 0.25))
        p.addCurve(
            to: CGPoint(x: rect.maxX - w * 0.1, y: rect.maxY),
            control1: CGPoint(x: rect.maxX, y: rect.maxY),
            control2: CGPoint(x: rect.maxX - w * 0.04, y: rect.maxY)
        )
        p.addLine(to: CGPoint(x: rect.minX + w * 0.1, y: rect.maxY))
        p.addCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY - h * 0.25),
            control1: CGPoint(x: rect.minX + w * 0.04, y: rect.maxY),
            control2: CGPoint(x: rect.minX, y: rect.maxY)
        )
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        p.addArc(center: CGPoint(x: rect.minX + r, y: rect.minY + r),
                 radius: r, startAngle: .degrees(180), endAngle: .degrees(-90), clockwise: false)
        p.closeSubpath()
        return p
    }
}
