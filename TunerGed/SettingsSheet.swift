import SwiftUI

private struct PresetRow: View {
    let preset: TunerViewModel.TuningPreset
    let isSelected: Bool
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.name)
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(.tint)
                }
            }
        }
    }

    private var subtitle: String {
        let speed = preset.responseSpeed.rawValue.capitalized
        let attack = preset.smoothAttackResponse
            ? String(format: "%.2fs attack", preset.attackWindow)
            : "no attack filter"
        let deadband = String(format: "%.1f¢ deadband", preset.displayDeadband)
        return "\(speed) · \(attack) · \(deadband)"
    }
}

struct SettingsSheet: View {
    @Environment(\.dismiss) var dismiss
    @State var vm: TunerViewModel
    @State private var showTipJar = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Reference Frequency") {
                    Picker("A4", selection: $vm.a4Frequency) {
                        Text("432 Hz").tag(432.0)
                        Text("440 Hz").tag(440.0)
                        Text("442 Hz").tag(442.0)
                        Text("444 Hz").tag(444.0)
                    }
                }

                Section("Needle Feel") {
                    ForEach(0..<TunerViewModel.tuningPresets.count, id: \.self) { i in
                        PresetRow(
                            preset: TunerViewModel.tuningPresets[i],
                            isSelected: vm.selectedPresetName == TunerViewModel.tuningPresets[i].name,
                            onTap: { vm.applyPreset(TunerViewModel.tuningPresets[i]) }
                        )
                    }
                }

                Section("Modes") {
                    Toggle("Chromatic", isOn: $vm.isChromatic)
                        .accessibilityLabel("Chromatic mode")
                        .accessibilityHint("Detect any note instead of open strings")

                    if !vm.isChromatic {
                        Toggle("Auto Detect Strings", isOn: $vm.autoMode)
                            .accessibilityLabel("Auto detect strings")
                            .accessibilityHint("Automatically identify which string is being played")
                    }
                }
                Section {
                    Button {
                        showTipJar = true
                    } label: {
                        Label("Support the Developer", systemImage: "heart")
                    }
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showTipJar) {
                TipJarView()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
