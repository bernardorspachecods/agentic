import SwiftUI

struct MenuRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        MenuRow(configuration: configuration)
    }

    private struct MenuRow: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovering = false

        private var isHighlighted: Bool {
            isEnabled && (isHovering || configuration.isPressed)
        }

        private var textRole: TextRole {
            isHighlighted ? .menuRowHighlighted : (isEnabled ? .menuRow : .menuRowDisabled)
        }

        var body: some View {
            configuration.label
                .textRole(textRole)
                .padding(.horizontal, DesignSystem.menuRowHorizontalInset)
                .padding(.vertical, DesignSystem.menuRowVerticalInset)
                .frame(maxWidth: .infinity, alignment: .leading)
                .menuRowBackground(isHighlighted: isHighlighted)
                .contentShape(Rectangle())
                .onHover { isHovering = $0 }
                .padding(.horizontal, -DesignSystem.menuRowHorizontalInset)
        }
    }
}
