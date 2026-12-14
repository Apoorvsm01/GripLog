import SwiftUI

struct TeamView: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        GLScreen(
            title: "Team",
            subtitle: store.teamName,
            scrolls: !store.teammates.isEmpty,
            trailing: { TabHeaderButtons() },
            bottomBar: { bottom }
        ) {
            if store.teammates.isEmpty {
                EmptyState(symbol: "person.2", title: "Just you so far",
                           message: "Invite drivers with a code so everyone shares the same tires and runs.")
                    .padding(.top, GL.s24)
            } else {
                members
            }
        }
    }

    @ViewBuilder
    private var bottom: some View {
        if store.teammates.isEmpty {
            VStack(spacing: 0) {
                PrimaryButton("Invite a teammate") { router.sheet = .inviteDrivers }
                    .coachTip(id: TipID.teamInvite, title: "Invite your team",
                              message: "Share your team code, or join a team that already has one.",
                              arrowEdge: .bottom)
                    .zIndex(1)
                TextLinkButton("Join with a code", weight: .regular) { router.sheet = .joinTeam }
            }
        } else {
            PrimaryButton("Invite a teammate", systemImage: "person.badge.plus") { router.sheet = .inviteDrivers }
        }
    }

    private var members: some View {
        VStack(alignment: .leading, spacing: GL.s12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("TEAM CODE").font(.glCaption).foregroundStyle(Color.glTextSecondary)
                    Text(store.teamCode).font(.system(size: 22, weight: .bold)).tracking(2)
                        .foregroundStyle(Color.glTextPrimary)
                }
                Spacer()
                if let url = URL(string: "https://griplog.app/join/\(store.teamCode)") {
                    ShareLink(item: url) {
                        Label("Share", systemImage: "square.and.arrow.up")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.glLink)
                    }
                }
            }
            .padding(GL.s16)
            .glCardBackground()

            SectionCaption("Members")
            GroupedCard(dividerInset: 60) {
                memberRow(name: "\(store.profile.firstName) (you)", detail: store.profile.email, badge: "Joined", joined: true)
                ForEach(store.teammates) { t in
                    memberRow(name: t.name, detail: t.email, badge: t.status == .joined ? "Joined" : "Invited",
                              joined: t.status == .joined)
                }
            }
        }
    }

    private func memberRow(name: String, detail: String, badge: String, joined: Bool) -> some View {
        HStack(spacing: GL.s12) {
            Text(String(name.prefix(1)).uppercased())
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.glAccent)
                .frame(width: 36, height: 36)
                .background(Color.glAccentSoft, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.glRow).foregroundStyle(Color.glTextPrimary)
                if !detail.isEmpty {
                    Text(detail).font(.glRowSub).foregroundStyle(Color.glTextSecondary)
                }
            }
            Spacer(minLength: GL.s8)
            Text(badge)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(joined ? Color.glAccent : Color.glTextSecondary)
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(joined ? Color.glAccentSoft : Color.black.opacity(0.06), in: Capsule())
        }
        .padding(.horizontal, GL.s12)
        .padding(.vertical, GL.s8)
        .frame(minHeight: GL.rowMinHeight)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Empty") {
    NavigationStack { TeamView() }
        .environment(AppStore.previewEmpty)
        .environment(Router())
}

#Preview("Members") {
    let store = AppStore.preview
    return NavigationStack { TeamView() }
        .environment(store)
        .environment(Router())
        .task {
            if store.teammates.isEmpty {
                store.inviteTeammates(emails: ["alex@mustangracing.com"])
                _ = store.joinTeam(code: "MST482")
            }
        }
}
