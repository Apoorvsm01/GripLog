import SwiftUI

struct InviteDriversView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var emails: [String] = [""]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var codeSize: CGFloat = 40

    private var validEmails: [String] {
        emails.map { $0.trimmingCharacters(in: .whitespaces) }.filter { $0.contains("@") && $0.contains(".") }
    }

    var body: some View {
        GLScreen(
            title: "Invite your drivers",
            subtitle: "Share the code or a link, or invite by email.",
            leading: { GLCloseButton() },
            trailing: { GLHeaderTextButton("Skip") { dismiss() } },
            bottomBar: {
                VStack(spacing: 0) {
                    PrimaryButton("Send invites") {
                        let count = validEmails.count
                        store.inviteTeammates(emails: validEmails)
                        GLHaptics.success()
                        GLAccessibility.announce(count == 1 ? "Invite sent" : "\(count) invites sent")
                        dismiss()
                    }
                    .disabled(validEmails.isEmpty)
                    TextLinkButton("Not now") { dismiss() }
                        .glCollapsesWithKeyboard()
                }
            }
        ) {
            VStack(alignment: .leading, spacing: GL.s12) {
                codeCard
                SectionCaption("Invite by email").padding(.top, GL.s4)
                GroupedCard(dividerInset: 52) {
                    ForEach(emails.indices, id: \.self) { i in
                        FormRowTextField(icon: "envelope", label: "Email", text: $emails[i],
                                         prompt: "name@example.com", keyboard: .emailAddress,
                                         capitalization: .never)
                    }
                    Button {
                        withAnimation(reduceMotion ? nil : .snappy) { emails.append("") }
                    } label: {
                        HStack(spacing: GL.s12) {
                            Image(systemName: "plus").frame(width: GL.iconTile).accessibilityHidden(true)
                            Text("Add another")
                            Spacer()
                        }
                        .font(.glRow)
                        .foregroundStyle(Color.glTextPrimary)
                        .padding(.horizontal, GL.s12)
                        .frame(minHeight: GL.rowMinHeight)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(RowPressStyle())
                }
            }
        }
    }

    private var codeCard: some View {
        VStack(spacing: GL.s8) {
            Text("TEAM CODE")
                .font(.glMicro)
                .foregroundStyle(.white)
            Text(store.teamCode)
                .font(.system(size: codeSize, weight: .bold))
                .tracking(2)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(.white)
                .padding(.horizontal, GL.s12)
                .accessibilityLabel("Team code \(store.teamCode.map(String.init).joined(separator: " "))")
            if let url = URL(string: "https://griplog.app/join/\(store.teamCode)") {
                ShareLink(item: url, message: Text("Join my team on GripLog with code \(store.teamCode)")) {
                    Label("Share invite link", systemImage: "link")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .background(Color.black.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, GL.s16)
        .background(
            GL.teamCardGradient,
            in: RoundedRectangle(cornerRadius: GL.cardRadius, style: .continuous)
        )
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    NavigationStack { InviteDriversView() }
        .environment(AppStore.preview)
        .environment(Router())
}

#Preview("AX3") {
    NavigationStack { InviteDriversView() }
        .environment(AppStore.preview)
        .environment(Router())
        .dynamicTypeSize(.accessibility3)
}
