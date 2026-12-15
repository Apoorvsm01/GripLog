# GripLog: walkthrough findings and 4-person demo script

Walked through on the iPhone 18 Pro simulator (iOS 27.2), branch `zuzu`, Debug build.
Everything below was seen on screen unless marked "from code".

## 1. What GripLog is

A tire log for autocross and track-day drivers. You pick a tire set once, log laps between heats
with a couple of taps, and the app tells you when a rotation is due. Drivers on the same team share
one set of tires through a team code.

It is currently a front-end prototype: all data is stored on the device (from code: `Persistence.swift`,
no networking anywhere), "Sign in with Apple" is a dummy button, and "Import from Calendar" adds
three sample events.

## 2. Screen map (what exists)

| Area | Screens | Works? |
|---|---|---|
| Onboarding | 3 swipeable intro pages, Skip / Next / Get Started | Yes, except page 2 art (see bugs) |
| Sign-in | Welcome back (Apple dummy, email + password), Forgot password, Create account, car profile | Apple path works; email needs an "@" and any password |
| Home | Finish-setup card and sheet, tire set hero card, Log laps dock (stepper, event picker, Log run), coach tips | Yes |
| Tires | Set list, Add set flow (name, details, rotation tracking), set detail with 3D car, Rotate tires, Delete set | Yes |
| Events | Empty state, Add event form, Import from Calendar | Yes |
| Team | Empty state, Invite drivers (team code MST482, share link, email invites), Join with a code (6 boxes) | Yes (local only) |
| Settings | Profile, 3D car toggle, notification toggles, rotate-every, calendar, export CSV, privacy, create account, sign out, replay onboarding, show tips again | Yes |
| Notifications | Bell sheet | Yes, but shows sample data |

Flow that worked end to end: onboarding, Apple sign-in, Finish setup, Add set "Set 1", Track rotations = yes,
Log run (toast with Undo, rotation countdown 9 to 8), Rotate tires pattern preview, Add event, Team invite and join screens.

## 3. Findings

### Bugs and polish (worth fixing before the demo)

1. **Onboarding page 2 has no illustration.** "Know when to rotate." shows a blank gap where the art should be.
   Pages 1 and 3 render. The asset `SplashRotate.imageset/splash-rotate.pdf` exists but is much smaller than the
   others (11 KB vs 29 KB for the team art), so the PDF may be broken or empty. I confirmed it stayed blank on a second screenshot.
2. **Rotate tires says "Drag tires to a new position, or pick a pattern."** but dragging isn't implemented
   (from code: no gesture in `RotateTiresView.swift`, and the 3D view has user interaction switched off).
   Only the three patterns work. Change the copy or build the drag.
3. **Notifications show sample data that contradicts the app.** For a new user with 1 run and no teammates it shows
   "Rotation due: Rear left", "Alex logged 3 runs, Set 1 · Detroit Autocross" and "Event tomorrow: Detroit Autocross".
   Home says rotate after 8 more runs, there is no Alex on the Team tab and no Detroit event. Reads as a bug on stage.
4. **Mismatched icons (look like placeholders).** On "Track tire rotations?" the "Yes, track rotations" row has a
   single-person icon and "No, just log runs" has a two-person icon. On New event, the Name field uses a person icon.
5. **A run logged with "No event" now counts toward the event I created afterwards.** Events shows
   "Set 1 · 1 run logged" for a brand-new event. I did not check the cause. It may be date matching, so confirm the intended behavior.
6. **Add your first set promises more than it shows.** Subtitle says "Name a set, then check each tire", but the screen is
   just a name field with a large empty area.
7. **3D car pops in about a second late** on Set detail and Rotate tires. For about a second you see only the FL/FR/RL/RR labels.
8. **Settings shows "Create account"** even when you are signed in with the Apple dummy.
9. **Coach tips come one after another** on first Home visit ("Log your first run", "Invite your team", "Add your first event"),
   and each one sits on top of the Log laps dock. Three taps on "Got it" before you can use the app.
10. **The Finish-setup sheet opens over Home on first launch** with a coach tip peeking out behind it ("Add your tire set").

### Rough edges while driving it in the simulator (may be simulator-only)

- The first tap after a sheet closes or a toast shows was sometimes ignored. Several times I had to tap twice.
- Typing into the email and password fields on sign-in did not register on my first try. It worked later on the New event form.
  For a live demo, use **Sign in with Apple** instead.
- After signing in, iOS showed a "Save Password?" system prompt. Tap Not Now.

### Looks good

- Clean, consistent orange design system with a header wash, a floating tab bar and a good dark hero card.
- Log run is genuinely fast: stepper, one button, toast with Undo, live "Rotate after N more runs".
- The 3D car with rotation patterns is the standout moment, with each pattern previewed as FL to RL arrows.
- Team code entry (6 boxes), 3D car toggle, replay onboarding and show tips again are thoughtful touches.

### Not tapped (read in code only)

Create account and car profile screens, Forgot password, notification permission primer, Privacy, Calendar import,
Export tire data (opens a share sheet), Send invites (outbound), Delete set (destructive), Save rotation.

### Git state

`zuzu` is branched from `main`. `GripLog/GripLog.xcodeproj/project.pbxproj` shows modified (opening the project in Xcode
usually does this) and `xcuserdata/` is untracked. Nothing has been committed. This file is also untracked.

## 4. Demo script (about 7 minutes, 4 presenters)

**Before you start (one person, 5 minutes):**
- Run on iPhone 18 Pro. Reset the app: long-press the app icon and delete it, or use Settings, Replay onboarding, Show tips again.
  A fresh install gives the cleanest start. Do a full run-through once beforehand.
- Put the phone in Do Not Disturb. Turn on screen mirroring or the simulator window on the projector.
- **Use "Sign in with Apple"**, not email.
- Decide what to say about Notifications (bug 3). Either fix it or say "sample notifications" when you get there.
- Pass the simulator to the next presenter at each handoff. Do not re-launch the app.

---

### Presenter 1: The problem and getting started (about 1:45)

*Screen: onboarding, sign-in, Home.*

> "In autocross you run a few laps, wait, run again. Which tire set was that? When did we last rotate?
> Most of us answer with a notes app or memory. GripLog fixes that."

- Swipe through the 3 onboarding pages while reading the headlines: *Log runs in seconds. Know when to rotate. Race as a team.*
- Tap **Get Started**, then **Sign in with Apple**. Say "this is a prototype, so sign-in is a stand-in."
- On Home, point at **Finish setup 0 of 3**: "The app walks you through three things: tires, team, event."
- Handoff line: "Let me hand over to [Name] to set up the tires."

### Presenter 2: Add a tire set and log a run, the core loop (about 2:00)

*Screen: Finish setup sheet, Add set flow, Home, Log laps dock.*

- Tap **Add your tire set**. Walk the flow: name "Set 1", tire details (optional, tap Continue), **Yes, track rotations**. There is a "Scan sidewall code" row on the details step that I did not test, so skip it unless you have tried it.
- Home now shows Set 1 with **IN USE**, laps, and **Rotate after 9 more runs**.
- Dismiss the coach tips with **Got it** as they appear ("these show once").
- Use the stepper to set laps, tap **Log run**. Point at the toast: "Run saved, and Undo if you fat-fingered it."
- Point at the counter: "9 more runs became 8. That's the whole loop: two taps between heats."
- Handoff: "Now what does that data become? [Name] will show you."

### Presenter 3: Tires, the 3D car, rotation and events (about 2:00)

*Screen: Tires tab, Set detail, Rotate tires, Events.*

- Tires tab, open **Set 1**. Wait a second for the 3D car. "Every set has its own car view, runs, laps, last rotated."
- Scroll to **Rotate tires**. Tap through **Front ↔ Rear, Cross, Side swap** and read the arrows (FL to RR, and so on).
  Do **not** say you can drag tires. **Back out without saving** unless you want a rotation recorded.
- Events tab: **Add event**, name it "Demo Day Autocross", Save. "Runs group by race day so you can compare sets and conditions."
- Mention **Import from Calendar** only as "coming soon" or "sample import", since it adds sample events.
- Handoff: "Racing is a team sport, so [Name] will cover sharing."

### Presenter 4: Team, settings, and what's next (about 1:30)

*Screen: Team tab, Invite, Join, Settings.*

- Team tab: **Invite a teammate**. Show the team code **MST482** and **Share invite link**.
  Do not press Send invites. Close with X.
- **Join with a code**: show the 6 boxes. "A driver types the code and sees the same tires and runs." Close it.
- Gear icon: Settings. Highlight **Rotate every 9 runs**, **Rotation reminders**, **Teammate logs**, **Show 3D car on Home**.
- Close with the honest roadmap: real accounts and a backend so team sharing actually syncs, a working calendar import,
  and drag-to-rotate. Then thank the audience and open for questions.

---

## 5. Likely questions, and honest answers

- **Does team sharing really sync?** Not yet. Data is stored on the device only. The team code and invites are the interface and the model, and the backend is next.
- **Is Sign in with Apple real?** No, it's a stand-in button for the prototype.
- **Can I export my data?** Yes, Settings has Export tire data (CSV), if you have data to export.
- **Does it work offline?** Yes, since everything is local right now.
- **What platforms?** iPhone, built in SwiftUI with a SceneKit 3D car.

## 6. Rehearsal checklist

- [ ] Fresh install, one full dry run, under 7 minutes
- [ ] Onboarding page 2 art fixed, or Presenter 1 does not linger on it
- [ ] Notifications sample data fixed or explained
- [ ] Phone in Do Not Disturb, mirroring tested, brightness up
- [ ] Each presenter knows their first and last tap, and the handoff line
- [ ] Nobody taps Delete set, Send invites or Save rotation during the demo (unless planned)
