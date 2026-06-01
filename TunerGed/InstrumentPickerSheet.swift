import SwiftUI

struct InstrumentPickerSheet: View {
    @Binding var selectedInstrument: Instrument
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Recent") {
                    // Headstock layout icons (decorative — just show 3+3 vs 6-in-line)
                    HStack(spacing: 24) {
                        layoutIcon(label: "3+3",   isSelected: selectedInstrument.headstockLayout == .threeAndThree,
                                   symbolName: "guitars")
                        layoutIcon(label: "6-in-line", isSelected: selectedInstrument.headstockLayout == .sixInLine,
                                   symbolName: "guitars")
                    }
                    .padding(.vertical, 8)
                }

                Section("All instruments") {
                    ForEach(InstrumentPresets.all) { inst in
                        Button {
                            selectedInstrument = inst
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(inst.name)
                                        .font(.headline)
                                        .foregroundStyle(Color.primary)
                                    Text("Standard")
                                        .font(.caption)
                                        .foregroundStyle(Color.secondary)
                                }
                                Spacer()
                                // Note badges
                                noteBadges(for: inst)
                                if inst.id == selectedInstrument.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Color.green)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Select tuning")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private func noteBadges(for inst: Instrument) -> some View {
        let displayStrings = inst.strings.prefix(6)
        FlowRow(items: Array(displayStrings)) { str in
            Text(str.note.displayName)
                .font(.system(size: 10, weight: .medium))
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(Color(white: 0.2))
                .foregroundStyle(Color(white: 0.8))
                .clipShape(RoundedRectangle(cornerRadius: 4))
        }
    }

    @ViewBuilder
    private func layoutIcon(label: String, isSelected: Bool, symbolName: String) -> some View {
        VStack(spacing: 6) {
            Circle()
                .stroke(isSelected ? Color.green : Color(white: 0.4), lineWidth: 2)
                .frame(width: 52, height: 52)
                .overlay(
                    Image(systemName: symbolName)
                        .font(.system(size: 22))
                        .foregroundStyle(isSelected ? Color.green : Color(white: 0.6))
                )
            Text(label)
                .font(.caption)
                .foregroundStyle(Color(white: 0.7))
        }
    }
}

// Simple horizontal wrapping layout for note badges
struct FlowRow<Item: Identifiable, Content: View>: View {
    let items: [Item]
    let content: (Item) -> Content

    var body: some View {
        HStack(spacing: 3) {
            ForEach(items) { item in content(item) }
        }
    }
}
