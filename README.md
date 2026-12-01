# DeskBuddy – Your Little Desktop Companion

A native macOS desktop pet (Swift · AppKit · SpriteKit) that lives on your desktop with its own
moods, needs and unpredictable behaviour. **This repository is Phase 1** of the plan below.

> ## ⚠️ Honest status
> Phase 1 was written in a Linux sandbox with **no Swift toolchain and no macOS**, so **nothing here has
> been compiled, run, or unit-tested yet.** I reviewed the code carefully, but expect to fix a few small
> compile errors on first build (most likely SpriteKit/AppKit API-signature nits). Please run the
> verification steps below and send me the compiler output or a screenshot and I'll fix whatever breaks
> before building Phase 2.

## Requirements
- macOS 12 (Monterey) or later; Apple Silicon or Intel
- Xcode 15+ (or Command Line Tools with Swift 5.9+): `xcode-select --install`

## Run it
```bash
cd DeskBuddy
swift test          # unit tests for the behaviour engine (pure Swift, no UI)
swift run DeskBuddy # launches the pet; look for the paw icon in the menu bar
```
Or open the folder in Xcode (`File ▸ Open…` → select `Package.swift`) and press ⌘R.

## Build a standalone .app and DMG
```bash
Scripts/build_app.sh   # → dist/DeskBuddy.app  (universal arm64 + x86_64, ad-hoc signed)
Scripts/make_dmg.sh    # → dist/DeskBuddy.dmg
```
First launch of an ad-hoc-signed app: right-click ▸ Open. To share it with others, sign with a
Developer ID certificate (`codesign --sign "Developer ID Application: …" --options runtime`) and
notarize with `xcrun notarytool submit dist/DeskBuddy.dmg --wait`, then `xcrun stapler staple`.

## Phase 1 verification checklist
1. `swift build` succeeds · 2. `swift test` passes · 3. A panda appears standing on top of the Dock
4. It walks, runs, jumps, yawns, sleeps (Zzz), wakes, stretches, waves, dances, laughs, looks around,
blows hearts · 5. Click = pet; click 3× fast = tickle; keep going = grumpy · 6. Drag it, release in mid-air:
it falls and lands · 7. Clicks on empty space around it reach the app underneath ·
8. Typing in another app is never interrupted · 9. Menu bar: hide/show, sleep/wake, snack, rename, size,
personality, always-on-top, click-through · 10. Settings persist across relaunch.

## What's in Phase 1
| Area | Status |
|---|---|
| Character | Panda, fully procedural vector art (Retina-sharp, no bitmaps), blinking, eye tracking, blush, soft shadow |
| Animations (17) | idle, walk, run, jump, sleep, wake up, yawn, stretch, wave, dance, laugh, look around, blow hearts, petted, dragged, falling, land (all with squash & stretch) |
| Brain | Finite state machine · 9 moods · energy/hunger/boredom needs · weighted random choice · time-of-day · anti-repetition · attention-seeking when ignored · 3 personality modes |
| Interaction | Pet, drag & drop with gravity, rapid-click reactions, snack, rename, speech bubbles |
| Desktop | Transparent borderless non-activating panel (never steals focus) · floats on all Spaces · stands on the Dock, respects menu bar/Dock via `visibleFrame` · pixel-accurate click-through · whole-pet click-through mode · menu bar icon · pauses on display sleep · 15/30/60 fps by activity |
| Storage | Local `UserDefaults` (JSON), tolerant of corruption and older versions |
| Tests | 23 XCTest cases for RNG, FSM, engine, settings |

## Roadmap (not built yet)
- **Phase 2** – 14+ more animations (eat, drink, ball, book, laptop, headphones, exercise, push-ups, cry, angry, bored, celebrate, chase/hide from cursor, climb edges, sit on Dock edge…) to reach 30+; cursor chase/hide
- **Phase 3** – SwiftUI settings window, outfits & unlockable accessories, launch at login (`SMAppService`), multi-monitor roaming, sound effects, full volume/speed/frequency controls
- **Phase 4** – Four more characters (cat, dragon, robot, penguin) via a shared `CharacterRig`
- **Phase 5** – Pomodoro, water/break/stretch reminders, focus mode, study tracking, jokes, mini-games (rock-paper-scissors, catch the ball), Easter eggs, birthday & seasonal events

## Known limitations of Phase 1
- Only the panda exists; it roams the screen it is on (drag it to move to another monitor).
- No sound, no settings window, no launch-at-login yet.
- No app icon yet (the bundle uses the default icon).
- Hard parts I could not verify: exact visual polish of the vector panda, mouse pass-through feel, and
  frame pacing — these need a real Mac.

## Privacy
Fully offline. No network code, no analytics, no screen capture, no keystroke monitoring, and no
permission prompts. The only global event hook is a *mouse-moved* monitor (used for click-through and
eye tracking), which macOS allows without Accessibility permission. Cursor position is read live and never stored.

## Layout
```
Package.swift
Sources/DeskBuddyCore   Pure Swift brain: Activity, PetStateMachine, BehaviorEngine, Needs, Dialogue, Settings
Sources/DeskBuddy       AppKit/SpriteKit app: PandaCharacter, PetScene, PetWindow, PetController, MenuBarController
Tests/DeskBuddyCoreTests
Scripts                 build_app.sh, make_dmg.sh, Info.plist
```
