import SwiftUI

struct InviteDriversView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var emails: [String] = [""]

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
                        store.inviteTeammates(emails: validEmails)
                        GLHaptics.success()
                        dismiss()
                    }
                    .disabled(validEmails.isEmpty)
                    TextLinkButton("Not now") { dismiss() }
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
                        withAnimation(.snappy) { emails.append("") }
                    } label: {
                        HStack(spacing: GL.s12) {
                            Image(systemName: "plus").frame(width: GL.iconTile)
                            Text("Add another")
                            Spacer()
                        }
                        .font(.glRow)
                        .foregroundStyle(Color.glTextPrimary)
                        .padding(.horizontal, GL.s12)
                        .frame(minHeight: 44)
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
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.85))
            Text(store.teamCode)
                .font(.system(size: 40, weight: .bold))
                .tracking(2)
                .foregroundStyle(.white)
            if let url = URL(string: "https://griplog.app/join/\(store.teamCode)") {
                ShareLink(item: url, message: Text("Join my team on GripLog with code \(store.teamCode)")) {
                    Label("Share invite link", systemImage: "link")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 34)
                        .background(Color.white.opacity(0.22), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, GL.s16)
        .background(
            LinearGradient(colors: [Color(hex: 0xEE7A38), Color(hex: 0xE76011)], startPoint: .top, endPoint: .bottom),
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
