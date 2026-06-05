import SwiftUI

struct TunerView: View {
    @State var vm: TunerViewModel

    var body: some View {
        ZStack {
            Color(red: 0.11, green: 0.11, blue: 0.12).ignoresSafeArea()

            VStack(spacing: 0) {
                header
                a4Bar
                needleSection
                promptLabel
                headstockSection
            }
        }
        .onAppear { vm.start() }
        .onDisappear { vm.stop() }
        .sensoryFeedback(.impact(weight: .medium, intensity: 0.7), trigger: vm.isInTune) { _, new in
            new && vm.hapticsEnabled
        }
        .sheet(isPresented: $vm.showInstrumentPicker) {
            InstrumentPickerSheet(selectedInstrument: $vm.instrument)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Button {
                    vm.showInstrumentPicker = true
                } label: {
                    HStack(spacing: 4) {
                        Text(vm.instrument.name)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.white)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.white)
                    }
                }
                .accessibilityLabel("Select instrument")
                .accessibilityHint("Opens instrument and tuning picker")
                .accessibilityValue("\(vm.instrument.name), \(vm.instrument.tuningName)")
                Text(vm.instrument.tuningName)
                    .font(.system(size: 13))
                    .foregroundStyle(Color(white: 0.6))
            }
            Spacer()
            HStack(spacing: 16) {
                if !vm.isChromatic {
                    HStack(spacing: 8) {
                        Text("AUTO")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color.white)
                        Toggle("", isOn: $vm.autoMode)
                            .labelsHidden()
                            .tint(Color.green)
                            .accessibilityLabel("Auto detect strings")
                            .accessibilityValue(vm.autoMode ? "on" : "off")
                    }
                }
                Button {
                    vm.isChromatic.toggle()
                } label: {
                    Text("CHROMATIC")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(vm.isChromatic ? Color.black : Color(white: 0.7))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(vm.isChromatic ? Color.green : Color(white: 0.25))
                        .clipShape(Capsule())
                }
                .accessibilityLabel("Chromatic mode")
                .accessibilityHint("Detect any note, not just open strings")
                .accessibilityValue(vm.isChromatic ? "on" : "off")
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    // MARK: - A4 Reference

    private var a4Bar: some View {
        HStack(spacing: 0) {
            Text("A4")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color(white: 0.5))
                .padding(.leading, 20)
                .padding(.trailing, 8)
            Picker("A4", selection: $vm.a4Frequency) {
                Text("432").tag(432.0)
                Text("440").tag(440.0)
                Text("442").tag(442.0)
                Text("444").tag(444.0)
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 200)
            .padding(.trailing, 20)
            Spacer()
        }
        .padding(.vertical, 6)
        .accessibilityLabel("A4 reference frequency")
        .accessibilityValue("\(Int(vm.a4Frequency)) Hz")
    }

    // MARK: - Needle

    private var needleSection: some View {
        NeedleView(
            centsDeviation: vm.centsDeviation,
            detectedNote: vm.detectedNote,
            detectedFrequency: vm.audio.detectedFrequency,
            targetFrequency: vm.selectedString.targetFrequency,
            pitchHistory: vm.pitchHistory,
            isActive: vm.detectedNote != nil,
            isInTune: vm.isInTune
        )
        .frame(height: 220)
        .padding(.horizontal, 0)
    }

    // MARK: - Prompt / deviation label

    @ViewBuilder
    private var promptLabel: some View {
        if vm.detectedNote == nil {
            Text("Start tuning by playing any string")
                .font(.system(size: 16))
                .foregroundStyle(Color(white: 0.75))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color(white: 0.15).opacity(0.6))
                .clipShape(Capsule())
                .padding(.horizontal, 40)
                .padding(.vertical, 12)
        } else {
            HStack(spacing: 8) {
                Text(vm.deviationLabel)
                    .font(.system(size: 15))
                    .foregroundStyle(Color.white)

                if !vm.isInTune {
                    Text("|")
                        .foregroundStyle(Color(white: 0.4))
                    Text("\(Int(abs(vm.centsDeviation).rounded())) cents")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(deviationColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(deviationColor.opacity(0.15))
                        .clipShape(Capsule())
                }
            }
            .padding(.vertical, 12)
        }
    }

    private var deviationColor: Color {
        switch vm.tuningDirection {
        case .inTune: return Color(red: 0.2, green: 0.85, blue: 0.4)
        case .sharp, .flat: return Color(red: 1, green: 0.3, blue: 0.3)
        }
    }

    // MARK: - Headstock

    private var headstockSection: some View {
        Group {
            if vm.isChromatic {
                VStack(spacing: 8) {
                    Image(systemName: "music.note")
                        .font(.system(size: 36))
                        .foregroundStyle(Color(white: 0.35))
                    Text("All notes")
                        .font(.system(size: 14))
                        .foregroundStyle(Color(white: 0.45))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                HeadstockView(
                    instrument: vm.instrument,
                    selectedStringIndex: vm.selectedStringIndex,
                    tunedStringIndices: vm.tunedStringIndices,
                    onStringTap: { idx in
                        vm.autoMode = false
                        vm.selectedStringIndex = idx
                    }
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }
}
