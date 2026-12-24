// Fixture for check-style.sh --self-test: every line marked `expect: <rule>` must be reported as
// that rule, and no other line may be reported. The fixture is never compiled.
import SwiftUI

struct Violations: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 2) { // expect: geometry
            Text("a")
                .font(.caption) // expect: font
            Text("b")
                .font(.system(.body, design: .monospaced)) // expect: font
            Text("c2")
                .bold() // expect: font
            Text("c3")
                .fontWeight(.semibold) // expect: font
            Text("c")
                .foregroundStyle(.secondary) // expect: foreground
            Text("d")
                .foregroundStyle(isOn ? DesignSystem.usageWarning : Color.primary) // expect: foreground
            Text("e")
                .foregroundColor(Color.red) // expect: foreground
            ProgressView()
                .tint(.orange) // expect: tint
            Text("f")
                .opacity(0.5) // expect: opacity
            Text("g")
                .opacity(dim) // expect: opacity
            Text("h")
                .padding(.horizontal, 12) // expect: geometry
            Text("i")
                .padding(8) // expect: geometry
            Text("j")
                .frame(width: 100, alignment: .leading) // expect: geometry
            Text("k")
                .background(.bar) // expect: background
            Text("l")
                .background(Color.gray) // expect: background
            Rectangle()
                .fill(Color.blue) // expect: shape-style
            Rectangle()
                .fill(.red) // expect: shape-style
            RoundedRectangle(cornerRadius: 6) // expect: geometry
            let swatch = NSColor.red // expect: color
            let other = Color(red: 1, green: 0, blue: 0) // expect: color
            let drawn = info[kCGWindowBounds as String] // expect: window-bounds
            HStack(spacing: 0) { // expect: geometry
                Spacer(minLength: 8) // expect: geometry
            }
        }
    }
}
