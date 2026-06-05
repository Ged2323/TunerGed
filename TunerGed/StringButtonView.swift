import SwiftUI

struct StringButtonView: View {
    let string: GuitarString
    let isSelected: Bool
    let isTuned: Bool
    let onTap: () -> Void

    private let size: CGFloat = 56

    var body: some View {
        Button(action: onTap) {
            ZStack {
                Circle()
                    .fill(isSelected ? Color.white : Color(white: 0.2))
                    .frame(width: size, height: size)
                    .overlay(
                        Circle()
                            .stroke(isTuned && !isSelected ? Color(red: 0.2, green: 0.85, blue: 0.4) : Color.clear,
                                    lineWidth: 2.5)
                    )
                Text(string.label)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(isSelected ? Color.black : (isTuned ? Color(red: 0.2, green: 0.85, blue: 0.4) : Color.white))
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(string.note.displayName) string")
        .accessibilityHint("Tap to select this string")
        .accessibilityValue(isSelected ? "selected" : (isTuned ? "tuned" : "not tuned"))
    }
}
