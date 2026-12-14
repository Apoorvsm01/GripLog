# GripLog — build spec (from Figma "V3 HiFi")

Source: Figma file `Lzl6s8WtnTy3YRiwecsV2g`, page `V3 HiFi` (node 168:5254).
References in this folder:
- `sections/1-splash.png` … `sections/7-settings.png` — rendered screens, one PNG per flow section.
- `v3-hifi-layers.xml` — full layer tree with exact text strings, positions and sizes (frames are 402×874 pt).
- `assets/splash-*.pdf` — vector illustrations for the 3 onboarding pages.

The app is **GripLog**: a tire log for autocross / track-day drivers and their team. In the design the brand
string reads "GenXYZ"; use **GripLog** everywhere instead. Design placeholders ("Label", "Tab 1", ★ icons,
"A Short Title Is Best") are replaced with the real content listed below.

Target: iPhone 16 (393×852 pt); layouts must also look right at 402×874 (iPhone 17 simulator, used for testing
because the iOS 27 runtime has no iPhone 16 device). SwiftUI only, iOS 26.0 deployment target, Swift 6 language
mode off (Swift 5 mode, `@MainActor` default isolation not required). No third-party packages.

## Design tokens (`DesignSystem/Theme.swift`)
| Token | Value |
|---|---|
| accent | `#E76011` (buttons use it at ~0.83 opacity over white → looks `#EB7B3A`) |
| accentSoft (icon tile bg) | accent at 0.12 opacity |
| textOnAccent | `#2B2F36` (button label colour is dark, not white) |
| textPrimary | `#1C1C1E` |
| textSecondary | `#5F636B` |
| surface | `#FFFFFF` |
| bgGrouped | `#F2F2F7` |
| ink (dark card / tooltip / Apple button) | `#2B2F36`, card gradient `#353A42` → `#1F2227` |
| link / destructive-ish text | `#C2410C` (burnt orange, used for "Skip", "Got it", "Not now", "Sign out") |
| radius: card 20, row group 20, button capsule, icon tile 8, dark car card 28 |
| spacing: 4 / 8 / 12 / 16 / 24; screen side padding 16 |

Typography: SF Pro. Large title 34 bold (tight tracking), subtitle 15 regular secondary, row label 17,
row value 17 secondary, section caption 13 semibold uppercase secondary, stat number 22 bold, stat label 12.

Shared components (`DesignSystem/Components.swift` etc.):
- **HeaderWash** — 300 pt tall background at the top of every screen: peach gradient (`#F4B98E` → `#F7D5BC`
  → `bgGrouped`) with 2–3 large soft blurred blobs. Screen bg below is `bgGrouped`.
- **ScreenHeader(title, subtitle, leading circle button?, trailing buttons/“Skip”/“Save”)** — circular 44 pt
  glass buttons (`.glassEffect()`), large title, subtitle.
- **PrimaryButton** — full-width capsule, 50 pt tall, accent fill, textOnAccent 17 regular.
- **TextLinkButton** — burnt-orange text button ("Skip", "Not now", "Join with a code", "Add a set").
- **GroupedCard / FormRow(icon, label, value, chevron?)** — white rounded group with hairline dividers; icon in a
  28 pt rounded accentSoft tile with accent-coloured SF Symbol.
- **StatTile(icon, label, value)** — white rounded tile, used in a row of 2 or 3.
- **CoachTooltip(title, message, onGotIt)** — dark `ink` bubble with a pointer arrow, white title (15 semibold),
  70% white message (13), "Got it" in accent at bottom right. Anchored above/below a target.
- **Toast** — dark capsule-ish bar "✓ Run 8 saved   Undo" shown above the tab bar for 4 s.
- **EmptyState(symbol, title, message)** — accent outline symbol, 20 semibold title, secondary message.
- **CarDiagramCard** — dark rounded card containing the 3D car (see 3D below) with FL/FR/RL/RR labels and a
  bottom status pill ("● No tire set yet · add one to start" / "● Set 1 · 0 runs · rotate every 9 runs" /
  "● Rotation due for Set 1 · 12 runs"); pill bg `#5A3424`-ish translucent brown, dot accent.
- **SignInWithAppleButton (dummy)** — custom black/ink capsule-rect button with `apple.logo` and "Sign in with
  Apple". It must NOT use AuthenticationServices; tapping just continues the flow as a signed-in user.

## 3D
`Car3D/CarSceneView.swift`: a SceneKit (`SceneView` / `SCNView` via `UIViewRepresentable`) low-poly sports car
built in code from primitives (chamfered boxes / capsules for body + cabin glass, 4 `SCNTube`/`SCNCylinder`
tires with rim). Camera looks top-down with a slight tilt so it matches the 2D layout in the design (car vertical,
front at top). Transparent background so it sits on the dark card. Tires are white/light grey; a tire flagged
"due" or selected glows accent. API: `CarSceneView(highlighted: Set<TirePosition>, swapAnimation: [TirePosition: TirePosition]?)`.
When a rotation pattern is chosen in Rotate tires, tires animate to their new positions. Gentle idle sway; respects
Reduce Motion.

## Images
- App icon: AI-generated (Figma image generation) → `Assets.xcassets/AppIcon.appiconset` (1024 single-size).
- Onboarding illustrations: the 3 PDFs in `assets/` → image sets `SplashLogRuns`, `SplashRotate`, `SplashTeam`
  (preserve vector data, template rendering OFF).

## Data (`Model/`)
`@Observable final class AppStore` injected via `.environment`, persisted as JSON to Application Support on every
change (Codable). Seed: team "Mustang Racing", team code "MST482", event "Detroit Autocross".
- `Profile { name, email, carMake, carModel, raceNumber }` (default Kevin Brooks, Mazda MX-5 Miata, #42)
- `TirePosition: FL FR RL RR` (+ display names "Front left" …)
- `TireSet { id, name, brand, model, size, year, isInUse, runCount, lastRotated: Date?, positions: [TirePosition: TirePosition] }`
- `Run { id, date, eventName, driver, setID, laps, kind: race|practice, tiresUsed: Set<TirePosition>, note }`
- `RaceEvent { id, name, date, location, setID, remind }`
- `Teammate { id, name/email, status: invited|joined }`
- `AppNotification { id, kind, title, subtitle, date }`
- Settings: `tracksRotations: Bool?` (nil = not chosen yet), `rotateEvery: Int = 9`, toggles for rotation
  reminders and teammate logs, `calendarConnected`.
- Flow flags: `hasSeenOnboarding`, `isSignedIn`, `seenTips: Set<String>`, `askedNotifications`.
- Derived: race laps total, laps total, `rotationDue(for set)` = runs since last rotation ≥ rotateEvery,
  setup checklist (tire set added, team invited, event added → "n of 3").
- `logRun(...)` returns the run so the toast can `undo`.

## Navigation & flows
Root: `!hasSeenOnboarding` → Onboarding; `!isSignedIn` → Sign in; else MainTabs.
1. **Onboarding** (section 1): paged 3 screens, page dots, "Next" + "Skip", last page "Get Started".
2. **Auth** (section 7, screens 06/05/08): *Welcome back* — dummy Sign in with Apple button, "or use email",
   email + password rows, "Forgot password?" link, "Sign in" button at bottom, plus a small "New here? Create
   account" link. Apple button or Create account → *Create account* (name, email, password, Continue, terms
   footnote) → *Your car* (Add photo tile using PhotosPicker, car make/model/race number, Continue) → main app.
   Email Sign in with any non-empty email → main app.
3. **MainTabs** — native iOS 26 `TabView` (liquid glass tab bar): Home (`house.fill`), Tires (`tire`),
   Events (`calendar`), Team (`person.2.fill`). Every tab's header has two trailing glass circle buttons:
   `bell` → Notifications list, `gearshape` → Settings (pushed or sheet).
4. **Home** (sections 2, 5, 6): title "Home", subtitle "Welcome to GripLog" (empty) or "Detroit Autocross · Kevin".
   - Empty: CarDiagramCard (no set), "Add tire set" button, stat tiles Race Laps / Laps / Tire sets (0),
     "Finish setup  0 of 3" checklist card with progress bar (Add your tire set / Invite your team / Add an event,
     each row tappable). First-run coach tips in order: "Add your tire set" (under the button) → "Invite your team"
     (pointing at Team tab) → "Add your first event" (pointing at Events tab). Each dismissed with Got it.
   - Set added: "Log a run" button, tip "Log your first run". Status pill per rules above.
   - After runs: title becomes the active set name ("Set 1"), tiles Race Laps / Laps / Last Rotated (only first two
     when rotations off). "Rotation due" pill + tire highlight when due; tapping the pill opens Rotate tires.
   - After saving a run: Toast "Run N saved · Undo". After the FIRST saved run, present the notification primer.
5. **Add a tire set** (section 3) sheet/stack: *Add your first set* (Set name, default "Set 1"; footnote; "Save
   set") → *Tire details* (Brand / Model / Size rows editable, "Scan sidewall code" row → simulated scan sheet that
   fills Falken / RT660 / 255/40R17; Skip; Continue) → *Track tire rotations?* (only if not chosen yet: "Yes, track
   rotations" / "No, just log runs") → done, back to Home.
6. **Log a run** (sections 5/6, screen 22): header "Log a run", subtitle "Saved to Set 1 · Detroit Autocross".
   Rotations on: rows Event / Driver / Set (pickers), "Laps" stepper (−/+), note field, "Save run".
   Rotations off: segmented Race / Practice at top, same rows, "Tires used" chips FL FR RL RR (toggle), note.
7. **Notification primer** (screen 18): dimmed sheet "Stay on top of your tires" — rows Rotation due /
   Teammate logged a run / Event day; "Turn on notifications" calls the real
   `UNUserNotificationCenter.requestAuthorization` (that produces the system alert); "Not now" dismisses.
8. **Tires tab** (screens Tires-Empty, 27 Tire Sets, 26 Rotate): empty state + tip + "Add tire set"; list of set
   cards (in-use set is a dark card with "In use" tag: "Falken RT660 · 2026", "12 runs · 4 events · Rotated Dec 5"),
   "Add a set" link. Set detail allows Set in use / Rotate tires (if rotations on) / delete.
   *Rotate tires*: segmented patterns "Front ↔ Rear", "Cross", "Side swap"; CarDiagramCard with 3D swap
   animation; "CHANGES" list ("Front left → Rear left" …); "Save rotation" resets runs-since-rotation and sets
   lastRotated = now.
9. **Events tab**: empty state "No events yet" + "Import from Calendar" link (dummy: shows a sheet with 3 sample
   events to import) + tip + "Add event". *New event* form: Name, Date (DatePicker), Location (optional), Tire
   set, "Remind me to log" toggle, Save in the header. List of events grouped Upcoming / Past.
10. **Team tab**: empty "Just you so far" + tip + "Invite a teammate" + "Join with a code". *Invite your drivers*:
    orange TEAM CODE card "MST482" with "Share invite link" (`ShareLink`), "INVITE BY EMAIL" rows + "Add another",
    "Send invites" (adds invited teammates), "Not now", Skip. *Join a team*: 6 single-char code boxes, "Join team",
    "Create a new team". With members: list of teammates with status.
11. **Settings** (screen 40): profile row (avatar initial, "Kevin", "Mazda MX-5 · #42" → edit profile = Your car
    screen), NOTIFICATIONS group toggles Track rotations / Rotation reminders / Teammate logs, "Rotate every 9 runs"
    picker; Calendar (Not connected), Export tire data (`ShareLink` of a generated CSV), Privacy, Create account,
    Sign out (returns to Sign in).
12. **Notifications** (screen 39): list rows with icon tile, title, subtitle, relative time.

## File layout & ownership
```
GripLog/
  project.yml                (xcodegen)  GripLog.xcodeproj (generated)
  GripLog/
    App/GripLogApp.swift, RootView.swift, MainTabView.swift
    DesignSystem/Theme.swift, Components.swift, HeaderWash.swift, CoachTooltip.swift, Toast.swift
    Model/Models.swift, AppStore.swift, Persistence.swift
    Car3D/CarSceneView.swift, CarDiagramCard.swift
    Features/Onboarding/…  Features/Auth/…  Features/Home/…  Features/Tires/…  Features/LogRun/…
    Features/Events/…  Features/Team/…  Features/Settings/…  Features/Notifications/…
    Assets.xcassets
```
Build gate: `xcodebuild -project GripLog/GripLog.xcodeproj -scheme GripLog -destination 'generic/platform=iOS Simulator' -derivedDataPath <own path> build`
must succeed with zero errors. Parallel agents each use their own `-derivedDataPath` and never touch the simulator.
