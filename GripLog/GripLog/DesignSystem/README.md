# GripLog DesignSystem & foundation API (read this instead of the source)

All views read the store with `@Environment(AppStore.self) private var store` and the router with
`@Environment(Router.self) private var router`. Previews: `.environment(AppStore.preview)` (populated) /
`AppStore.previewEmpty`, plus `.environment(Router())`. See the "Components gallery" preview in Components.swift.

## Theme.swift
- Colours: `.glAccent .glAccentSoft .glButtonFill .glTextOnAccent .glTextPrimary .glTextSecondary .glSurface .glBGGrouped .glInk .glInkTop .glInkBottom .glLink .glDivider .glPill`; `Color(hex: 0xE76011)`.
- `GL.pad (16) GL.s4/s8/s12/s16/s24 GL.cardRadius (20) GL.carCardRadius (28) GL.tileRadius (8) GL.buttonHeight (50) GL.circleButton (44) GL.iconTile (28)`; `GL.inkGradient` (dark card fill).
- Fonts: `.glLargeTitle .glSubtitle .glRow .glRowStrong .glValue .glCaption .glFootnote .glRowSub .glStatNumber .glStatLabel .glTipTitle .glTipMessage .glEmptyTitle`.
- `view.glCardBackground(radius:)` white rounded background; `GLHaptics.tap()/.success()`.

## HeaderWash.swift
- `GLScreen(title:subtitle:scrolls:leading:trailing:bottomBar:content:)` — screen container (bgGrouped + peach wash + large title). Navigation bar is hidden. Only `title` and `content` are required:
  `GLScreen(title: "Tires", subtitle: "2 sets", trailing: { TabHeaderButtons() }, bottomBar: { PrimaryButton("Add tire set") { } }) { GroupedCard { ... } }`
  `bottomBar` is pinned with `safeAreaInset` (above home indicator / tab bar). `scrolls: false` for fixed layouts.
- `GLCircleButton(systemName:accessibilityLabel:action:)` 44pt glass; `GLBackButton()` / `GLCloseButton()` (dismiss) for `leading:`; `GLHeaderTextButton("Skip") { }` for `trailing:`.
- `TabHeaderButtons()` bell + gear -> sets `router.sheet = .notifications / .settings`. Use as `trailing:` on every tab root.
- `HeaderWash()` the raw background (normally unused directly).

## Components.swift
- `PrimaryButton("Save set", systemImage: nil) { }` (use `.disabled(!valid)`); `TextLinkButton("Add a set") { }`; `AppleSignInButton { }` (dummy).
- `GroupedCard { row; row }` adds hairline dividers between children; `GroupedCard(dividerInset: 52)`.
- `FormRow(icon: "tag", label: "Brand", value: "Falken", showsChevron: true) { action }`; label-only `FormRow(icon:label:sublabel:showsChevron:labelColor:action:)`; custom trailing `FormRow(icon:label:) { trailingView }`.
- `FormRowTextField(icon:label:text: $s, prompt:isSecure:keyboard:capitalization:)`; `FormRowToggle(icon:label:isOn: $b)`; `LabeledField("Name", text: $s, isSecure:...)` (standalone white field with caption above).
- `IconTile("flag")`; `StatTile(icon:label:value:)` (put 2–3 in `HStack(spacing: 8)`); `SectionCaption("CHANGES")`.
- `EmptyState(symbol: "tire", title:, message:)`; `ChecklistRow(title:subtitle:isDone:action:)`; `GLProgressBar(value: 0...1)`.
- `SegmentedPills(selection: $pattern, options: RotationPattern.allCases) { $0.title }` (generic over Hashable).
- `.buttonStyle(GLPrimaryButtonStyle())`, `RowPressStyle` for custom tappable rows.

## CoachTooltip.swift
- `CoachTooltip(title:message:arrowEdge: .top|.bottom, arrowOffset:) { gotIt }` raw bubble.
- `view.coachTip(id: TipID.addSet, title:, message:, arrowEdge: .top, arrowOffset: 0, width: 300, isActive: true, onDismiss: nil)` — shows bubble below (`.top` arrow) / above (`.bottom` arrow) the view until "Got it", then `store.markTipSeen(id)`. Give the host view/its container `.zIndex(1)` if siblings overlap it.
- Ownership: Home screen draws `TipID.addSet` and `TipID.logRun`; **MainTabView draws `inviteTeam` and `addEvent`** (they point at native tab items; they appear on Home after `addSet` is seen). `addTireSet` auto-marks `addSet` seen. Tires/Events/Team tabs draw `tiresAdd/eventsAdd/teamInvite` themselves.

## Toast.swift
- `@State var toast: ToastItem?`; `view.toast(item: $toast)`; `toast = ToastItem(message: "Run 8 saved", actionTitle: "Undo") { store.undoRun(id: run.id) }`. Auto-dismisses after 4 s, sits above the tab bar when applied inside a tab.

## Car3D/CarDiagramCard.swift
- `CarDiagramCard(status: store.statusLine, highlighted: [.rl], pattern: .cross, onStatusTap: { router.sheet = .rotate(id) })` — all params optional. Pattern shows "→ RL" under each corner label.

## Router (App/Router.swift)
- `router.selectedTab = .tires` (`AppTab`: home, tires, events, team).
- `router.sheet = .addTireSet | .notificationPrimer | .settings | .notifications | .rotate(UUID) | .addEvent | .inviteDrivers | .joinTeam | .editProfile`; `router.present(_)`, `router.dismissSheet()`.
- MainTabView wraps EVERY sheet in its own `NavigationStack`: feature views must NOT create their own `NavigationStack`; use `NavigationLink`/`.navigationDestination` to push. RootView likewise wraps `SignInView` in a stack. Dismiss with `@Environment(\.dismiss)`. Tab roots are inside a `NavigationStack` from MainTabView.
- `SettingsView` pushes/presents sub-screens itself; `.editProfile` presents `CarProfileView(isEditing: true)`.

## Models (Model/Models.swift)
`TirePosition (.short, .name)`, `RotationPattern (.title, .mapping)`, `Profile (.firstName .initial .carSummary, Profile.default)`, `TireSet (.detailLine, positions)`, `Run`, `RaceEvent`, `Teammate (.status invited|joined)`, `AppNotification (.symbol, .timeText())`, `SetupProgress (.doneCount .label .fraction)`, `TipID`. All Codable, Identifiable (UUID).

## AppStore (Model/AppStore.swift) — `@Observable @MainActor`
State (all directly bindable, all auto-persisted): `hasSeenOnboarding isSignedIn seenTips askedNotifications profile tireSets runs events teamName teamCode teammates notifications tracksRotations(Bool?) rotateEvery rotationReminders teammateLogs calendarConnected showCarOnHome`.
- Auth/flow: `completeOnboarding()`, `signIn(email:) -> Bool` (non-empty email), `signInWithAppleDummy()` (signs in at once), `createAccount(name:email:)` (**does not sign in**), `finishSignUp()` (signs in; call at end of CarProfileView when not editing), `updateProfile(_:)`, `signOut()`, `resetAll()`.
- Tire sets: `addTireSet(_:) -> TireSet` (first set auto in-use), `updateTireSet(_:)`, `deleteTireSet(id:)`, `setInUse(id:)`, `setTracksRotations(_:)`, `rotate(setID:pattern:)`, `tireSet(id:)`, `activeSet`.
- Runs: `logRun(eventName:driver:setID:laps:tiresUsed:note:date:) -> Run` (discardable), `undoRun(id:)`, `runs(for: set)`, `runsSinceRotation(for:)`, `isRotationDue(for:)`, `isActiveSetRotationDue`, `lapsTotal`, `shouldShowNotificationPrimer` (true right after the first run, if not yet asked), `markAskedNotifications()`.
- Events: `addEvent(_:)`, `deleteEvent(id:)`, `importSampleEvents()`, `upcomingEvents`, `pastEvents`, `currentEvent`.
- Team: `inviteTeammates(emails:)`, `joinTeam(code:) -> Bool` ("MST482" or any 6 alphanumerics), `createNewTeam(name:)`.
- Tips: `markTipSeen(_:)`, `isTipSeen(_:)`.
- Derived: `setupProgress` (`.doneCount`, `.label` "1 of 3", `.hasTireSet/.hasTeam/.hasEvent`), `statusLine`, `homeTitle`, `homeSubtitle`, `notifications`, `csvExport() -> String`, `csvExportFileURL() -> URL?` (for `ShareLink`).
- `AppStore.preview`, `AppStore.previewEmpty`, `AppStore(persistence: nil)` for in-memory.
- "Rotated" semantics: `rotate` sets `lastRotated = now`; runs-since-rotation counts runs dated after that.

## Accessibility (WCAG 2.1 AA) additions
- Tokens: `glTextSecondary #4A4E55`, `glTextSecondaryOnWash` (subtitles on the wash), `glLink #8A3208`, `glLinkOnWash` (header text buttons), `glAccentOnDark` (accent text on ink), `glAccentIcon` (accent glyphs/borders on light), `glPlaceholder`, `glDanger`, `glBorderStrong`, `glButtonFill` (opaque) / `glButtonFillDisabled` / `glButtonLabelDisabled`. Never use `glAccent` for small text.
- `Contrast.swift`: `Contrast.contrastRatio(_:_:)`, `ContrastAudit.failures()` (asserted at DEBUG launch), `#Preview("Contrast audit")`. Add every new fg/bg token pair to `ContrastAudit.pairs`.
- Fonts are Dynamic Type text styles; use `StatTileRow` (not `HStack`) for stat tiles; `FormRow`, `SegmentedPills` re-flow at accessibility sizes.
- `GLScreen`: tab roots (only `trailing:`) put the title and buttons on one row; screens with `leading:` get a compact 44pt control row. The wash height follows the header. The bottom bar has an opaque background; hide secondary bar actions while typing with `.glCollapsesWithKeyboard()` (`.accessibilitySizes` to only do so at AX sizes). `@Environment(\.glKeyboardVisible)`.
- `glAnimation(_:value:)` replaces `.animation` (skips on Reduce Motion); `GLAccessibility.announce("...")` posts a VoiceOver announcement.
- `OnboardingView(onFinish:)`, `store.resetTips()` (Settings > Help).

## Motion (Motion.swift and friends)
- Every animation honours Reduce Motion (`@Environment(\.accessibilityReduceMotion)`): opacity-only or none.
- `CheckmarkShape` (use with `.trim`), `.glStaggeredEntrance(index:isActive:)` + `GLEntranceSession.shouldPlay("screen")` / `.glEntranceCompletes("screen")` (list entrance, first appearance per session), `.transition(.glRowInsertion)`.
- `CoachBubble(isPresented:...)` is the animated bubble (grows from its arrow tip); `.coachTip(..., highlight: Capsule())` also draws the faint orange ring. `CoachTipGate` spaces tips ~0.45 s apart.
- Tokens: `glTile #FCE7DB`, `glSuccess #1E7A55`, `glSuccessTint #E7F5EE` (all in `ContrastAudit.pairs`).
- Home: `LapDock` (pinned Liquid Glass Log laps dock, `LapsCounter`, `SaveCelebration`) in `Features/Home/LapDock.swift`; `SetHeroCard` is the ink set card; the Finish setup row opens a medium checklist sheet. There is no Log a run sheet; switch to Home with `router.selectedTab = .home`.
