import SwiftUI

struct SVGAPreviewActionButton: View {
    let title: String
    let systemName: String
    let tint: Color
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: systemName)
                    .font(.system(size: 18, weight: .semibold))
                Text(title)
                    .font(FontUtility.buttonFont())
            }
            .foregroundStyle(isEnabled ? tint : Color.white.opacity(0.45))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color.white.opacity(isEnabled ? 0.08 : 0.04))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}
