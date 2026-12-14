import SwiftUI

struct RotateTiresView: View {
    let setID: UUID
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var pattern: RotationPattern = .frontToRear
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        GLScreen(
            title: "Rotate tires",
            subtitle: "Drag tires to a new position, or pick a pattern.",
            leading: { GLBackButton() },
            bottomBar: {
                PrimaryButton("Save rotation") {
                    store.rotate(setID: setID, pattern: pattern)
                    GLHaptics.success()
                    dismiss()
                }
                .disabled(store.tireSet(id: setID) == nil)
            }
        ) {
            VStack(alignment: .leading, spacing: GL.s16) {
                SegmentedPills(selection: $pattern, options: RotationPattern.allCases) { $0.title }
                CarDiagramCard(status: nil, pattern: pattern)
                VStack(alignment: .leading, spacing: GL.s8) {
                    SectionCaption("CHANGES")
                    GroupedCard(dividerInset: 0) {
                        ForEach(TirePosition.allCases) { pos in
                            changeRow(from: pos, to: pattern.mapping[pos] ?? pos)
                        }
                    }
                }
            }
            .padding(.bottom, GL.s8)
        }
    }

    private func changeRow(from: TirePosition, to: TirePosition) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: GL.s4))
            : AnyLayout(HStackLayout(spacing: GL.s12))
        return HStack(spacing: GL.s12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.glInk)
                .frame(width: 8, height: 22)
            layout {
                Text(from.name).font(.glRow).foregroundStyle(Color.glTextPrimary)
                if !typeSize.isAccessibilitySize { Spacer(minLength: GL.s8) }
                HStack(spacing: GL.s8) {
                    Image(systemName: "arrow.right").font(.system(size: 12, weight: .medium))
                    Text(to.name).font(.glValue)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(Color.glTextSecondary)
        .padding(.vertical, GL.s8)
        .padding(.horizontal, GL.s12)
        .frame(minHeight: GL.rowMinHeight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(from.name) to \(to.name)")
    }
}

#Preview {
    let store = AppStore.preview
    return NavigationStack { RotateTiresView(setID: store.activeSet?.id ?? UUID()) }
        .environment(store)
        .environment(Router())
}

#Preview("xxxLarge") {
    let store = AppStore.preview
    return NavigationStack { RotateTiresView(setID: store.activeSet?.id ?? UUID()) }
        .environment(store)
        .environment(Router())
        .dynamicTypeSize(.xxxLarge)
}
