import SwiftUI

struct TeamView: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var avatarSize: CGFloat = 36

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
        .glEntranceCompletes("team")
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
                    .glCollapsesWithKeyboard()
            }
        } else {
            PrimaryButton("Invite a teammate", systemImage: "person.badge.plus") { router.sheet = .inviteDrivers }
        }
    }

    private var members: some View {
        VStack(alignment: .leading, spacing: GL.s12) {
            codeCard
            .padding(GL.s16)
            .glCardBackground()
            .glStaggeredEntrance(index: 0, isActive: GLEntranceSession.shouldPlay("team"))

            SectionCaption("Members")
            GroupedCard(dividerInset: 60) {
                memberRow(name: "\(store.profile.firstName) (you)", detail: store.profile.email, badge: "Joined", joined: true)
                    .glStaggeredEntrance(index: 1, isActive: GLEntranceSession.shouldPlay("team"))
                ForEach(Array(store.teammates.enumerated()), id: \.element.id) { index, t in
                    memberRow(name: t.name, detail: t.email, badge: t.status == .joined ? "Joined" : "Invited",
                              joined: t.status == .joined)
                        .glStaggeredEntrance(index: index + 2, isActive: GLEntranceSession.shouldPlay("team"))
                        .transition(.glRowInsertion)
                }
            }
        }
    }

    private var codeCard: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                codeText
                Spacer()
                shareLink
            }
            VStack(alignment: .leading, spacing: GL.s8) {
                codeText
                shareLink
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var codeText: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("TEAM CODE").font(.glCaption).foregroundStyle(Color.glTextSecondary)
            Text(store.teamCode).font(.glStatNumber).tracking(2)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(Color.glTextPrimary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Team code")
        .accessibilityValue(store.teamCode.map(String.init).joined(separator: " "))
    }

    @ViewBuilder private var shareLink: some View {
        if let url = URL(string: "https://griplog.app/join/\(store.teamCode)") {
            ShareLink(item: url) {
                Label("Share", systemImage: "square.and.arrow.up")
                    .font(.glLinkLabel())
                    .foregroundStyle(Color.glLink)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Share team invite link")
        }
    }

    private func memberRow(name: String, detail: String, badge: String, joined: Bool) -> some View {
        let badgeView = Text(badge)
            .font(.glBadge)
            .foregroundStyle(joined ? Color.glAccentIcon : Color.glTextSecondary)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(joined ? Color.glAccentSoft : Color.black.opacity(0.06), in: Capsule())
        return HStack(spacing: GL.s12) {
            Text(String(name.prefix(1)).uppercased())
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.glAccentIcon)
                .frame(width: avatarSize, height: avatarSize)
                .background(Color.glAccentSoft, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.glRow).foregroundStyle(Color.glTextPrimary)
                if !detail.isEmpty {
                    Text(detail).font(.glRowSub).foregroundStyle(Color.glTextSecondary)
                }
                if typeSize.isAccessibilitySize { badgeView.padding(.top, 2) }
            }
            Spacer(minLength: GL.s8)
            if !typeSize.isAccessibilitySize { badgeView }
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
