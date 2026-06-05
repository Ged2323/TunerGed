import SwiftUI

struct InstrumentPickerSheet: View {
    @Binding var selectedInstrument: Instrument
    @Environment(\.dismiss) private var dismiss

    private var guitarPresets: [Instrument] {
        InstrumentPresets.all.filter { $0.name.contains("Guitar") }
    }
    private var bassPresets: [Instrument] {
        InstrumentPresets.all.filter { $0.name.contains("Bass") }
    }
    private var otherPresets: [Instrument] {
        InstrumentPresets.all.filter { !$0.name.contains("Guitar") && !$0.name.contains("Bass") }
    }

    var body: some View {
        NavigationStack {
            List {
                instrumentSection(title: "Guitar", presets: guitarPresets)
                instrumentSection(title: "Bass", presets: bassPresets)
                instrumentSection(title: "Other", presets: otherPresets)
            }
            .navigationTitle("Select tuning")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder
    private func instrumentSection(title: String, presets: [Instrument]) -> some View {
        if !presets.isEmpty {
            Section(title) {
                ForEach(presets) { inst in
                    Button {
                        selectedInstrument = inst
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(inst.name)
                                    .font(.headline)
                                    .foregroundStyle(Color.primary)
                                Text(inst.tuningName)
                                    .font(.caption)
                                    .foregroundStyle(Color.secondary)
                            }
                            Spacer()
                            noteBadges(for: inst)
                            if inst.id == selectedInstrument.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Color.green)
                            }
                        }
                    }
                    .accessibilityLabel("\(inst.name), \(inst.tuningName) tuning")
                    .accessibilityHint("Tap to select")
                    .accessibilityValue(inst.id == selectedInstrument.id ? "selected" : "")
                }
            }
        }
    }

    @ViewBuilder
    private func noteBadges(for inst: Instrument) -> some View {
        HStack(spacing: 3) {
            ForEach(inst.strings.prefix(6)) { str in
                Text(str.note.displayName)
                    .font(.system(size: 10, weight: .medium))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Color(white: 0.2))
                    .foregroundStyle(Color(white: 0.8))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }
        }
    }
}
