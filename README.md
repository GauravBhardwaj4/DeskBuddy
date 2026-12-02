# 🐼 DeskBuddy — Your Little Desktop Companion

![Platform](https://img.shields.io/badge/Platform-macOS-black?logo=apple)
![Swift](https://img.shields.io/badge/Swift-5.9+-F05138?logo=swift&logoColor=white)
![Framework](https://img.shields.io/badge/Framework-SpriteKit-blue)
![Stable](https://img.shields.io/badge/Stable-v1.1-brightgreen)
![Development](https://img.shields.io/badge/Development-v1.2-orange)
![Privacy](https://img.shields.io/badge/Privacy-Offline-success)

DeskBuddy is an interactive, native macOS desktop companion built using Swift, AppKit and SpriteKit.

Meet **Bamboo**, a little panda who lives on your desktop, develops moods, gets hungry, sleeps, plays, reacts to your interactions and keeps you company throughout the day.

Unlike traditional desktop widgets, DeskBuddy is designed to feel like a living character with its own personality, emotions and unpredictable behaviour.

---

## ✨ Features

### 🐼 Meet Bamboo

- Fully procedural vector character with Retina-sharp graphics.
- Smooth character animations without external image assets.
- Dynamic facial expressions, blinking and eye tracking.
- Natural body movement, squash and stretch effects.
- Independent personality and emotional behaviour.
- Autonomous activities throughout the day.

### 🎭 Animations and Activities

Bamboo supports a variety of interactive and autonomous animations, including:

| Everyday activities | Special activities |
|---|---|
| Walking | Coding |
| Running | Reading |
| Jumping | Listening to music |
| Sleeping | Drinking coffee |
| Waking up | Weightlifting |
| Yawning | Skateboarding |
| Stretching | Juggling |
| Dancing | Meditation |
| Waving | Eating bamboo |
| Laughing | Surprise reactions |
| Looking around | Blowing hearts |
| Falling and landing | Interactive feeding |

### 🍿 Interactive Feeding — v1.1

Right-click Bamboo and choose something to feed him.

| Food | Bamboo's reaction |
|---|---|
| 🌶️ Chilli | Eats the chilli, reacts to the spice and runs around crying. |
| 🍿 Popcorn | Pulls out a popcorn tub and enjoys eating for approximately 30 seconds. |
| 🎋 Bamboo sticks | Happily enjoys his favourite snack with affectionate reactions. |

Each food has its own animation, timing and emotional response.

### 🪟 Interactive Window Perching — v1.2

**Currently under development and testing.**

Bamboo is learning to interact with application windows as physical platforms.

- Drag and drop Bamboo onto window edges.
- Magnetic snapping near window boundaries.
- Walk and run along application windows.
- Follow moving windows.
- Eat and sleep while standing on windows.
- Fall when a supporting window is minimized, closed or covered.
- Improved randomized movement.
- Height-based falling reactions.

Planned emotional reactions include innocent expressions after small falls and funny crying animations after larger falls.

### 🧠 Intelligent Behaviour Engine

DeskBuddy uses a custom behaviour engine rather than a fixed animation sequence.

The engine includes:

- Finite State Machine (FSM).
- Nine emotional moods.
- Energy, hunger and boredom management.
- Weighted random activity selection.
- Time-of-day awareness.
- Anti-repetition logic.
- Attention-seeking behaviour.
- Three configurable personality modes.
- User interaction-based emotional responses.

### 🖱️ Desktop Interaction

- Drag and drop with gravity.
- Click to pet Bamboo.
- Rapid clicks trigger ticklish or grumpy reactions.
- Interactive right-click context menu.
- Dynamic speech bubbles.
- Transparent desktop overlay.
- Click-through support.
- Always-on-top configuration.
- Menu bar controls.
- Persistent local settings.

DeskBuddy is designed to remain unobtrusive while you work.

---

## 🎮 Controls

| Action | Interaction |
|---|---|
| Pet Bamboo | Left-click |
| Tickle Bamboo | Click repeatedly |
| Pick up Bamboo | Click and drag |
| Drop Bamboo | Release the mouse |
| Feed Bamboo | Right-click → Feed Bamboo |
| Sleep or wake | Context menu or menu bar |
| Change personality | Menu bar settings |
| Resize Bamboo | Menu bar settings |
| Rename Bamboo | Menu bar settings |
| Hide or show | Menu bar |
| Enable click-through | Menu bar settings |

---

## 🛠️ Technology Stack

| Technology | Purpose |
|---|---|
| Swift | Primary programming language |
| AppKit | Native macOS window management |
| SpriteKit | Character rendering and animation |
| CoreGraphics | Window detection and screen geometry |
| Swift Package Manager | Build and dependency management |
| XCTest | Behaviour engine unit testing |
| UserDefaults | Local settings persistence |
| Git and GitHub | Version control and development |

---

## 🏗️ Architecture

DeskBuddy separates its core behaviour logic from its macOS-specific rendering and interaction layers.

```text
                  DeskBuddy
                      │
          ┌───────────┴───────────┐
          │                       │
    DeskBuddyCore              DeskBuddy
          │                       │
    Behaviour Engine         PetController
    State Machine                 │
    Needs & Moods          ┌──────┼─────────┐
    Activity Planning      │      │         │
    Dialogue           PetScene PetWindow WindowTracker
    Settings               │
                     PandaCharacter
```

### Core Engine

Responsible for activity selection, emotional states, personality, needs and behaviour transitions.

### Application Layer

Responsible for rendering, animations, window management, gravity, user interactions and feeding.

### Window Tracking

Uses native macOS window metadata and screen coordinates to identify potential supporting surfaces for Bamboo.

---

## 📁 Project Structure

```text
DeskBuddy/
├── Package.swift
├── README.md
│
├── Sources/
│   ├── DeskBuddyCore/
│   │   ├── Activity.swift
│   │   ├── BehaviorEngine.swift
│   │   ├── PetStateMachine.swift
│   │   └── Core behaviour and settings components
│   │
│   └── DeskBuddy/
│       ├── AppDelegate.swift
│       ├── PandaCharacter.swift
│       ├── PetController.swift
│       ├── PetScene.swift
│       ├── PetWindow.swift
│       ├── MenuBarController.swift
│       └── WindowTracker.swift
│
├── Tests/
│   └── DeskBuddyCoreTests/
│
└── Scripts/
    ├── build_app.sh
    ├── make_dmg.sh
    └── Info.plist
```

The window tracking component belongs to the v1.2 development branch.

---

## 💻 System Requirements

- macOS 12 Monterey or later.
- Apple Silicon or Intel Mac.
- Xcode 15 or later.
- Swift 5.9 or later.

Install Apple's Command Line Tools if required:

```bash
xcode-select --install
```

---

## 🚀 Getting Started

### 1. Clone the repository

```bash
git clone https://github.com/GauravBhardwaj4/DeskBuddy.git
cd DeskBuddy
```

### 2. Build the project

```bash
swift build
```

### 3. Run the unit tests

```bash
swift test
```

### 4. Launch DeskBuddy

```bash
swift run DeskBuddy
```

Bamboo will appear on your desktop. Look for the paw icon in the macOS menu bar to access additional controls.

### Run using Xcode

1. Open Xcode.
2. Open the project's `Package.swift` file.
3. Select the DeskBuddy executable scheme.
4. Press `⌘ + R`.

### Try the experimental v1.2 features

```bash
git switch featureV1.2
swift run DeskBuddy
```

Experimental features may contain bugs and are subject to change.

---

## 📦 Build a Standalone macOS Application

Generate the application bundle:

```bash
bash Scripts/build_app.sh
```

Expected output:

```text
dist/DeskBuddy.app
```

Generate a DMG installer:

```bash
bash Scripts/make_dmg.sh
```

Expected output:

```text
dist/DeskBuddy.dmg
```

Locally built applications may be ad-hoc signed. Public distribution requires appropriate Apple Developer ID signing and notarization.

---

## 🧪 Quality Assurance and Testing

DeskBuddy includes XCTest coverage for its core behaviour engine and state management.

### Automated testing areas

- Random number generation.
- Finite state machine transitions.
- Behaviour selection.
- Emotional and personality logic.
- Settings validation.
- Settings persistence.

### Manual regression testing

- Application launch and termination.
- Character animations.
- Mouse interaction and drag-and-drop.
- Gravity and landing behaviour.
- Feeding animations.
- Sleep and wake transitions.
- Menu bar functionality.
- Click-through behaviour.
- Settings persistence.
- Window-edge snapping.
- Window movement and resizing.
- Window minimization and closure.
- Background window occlusion.
- Height-based falling reactions.

Window-related regression testing is ongoing as part of v1.2 development.

---

## 📌 Version History

| Version | Description | Status |
|---|---|---|
| v1.0 | Core desktop pet, behaviour engine and character animations | Completed |
| v1.1 | Interactive feeding and context menu enhancements | Completed |
| v1.2 | Window perching, improved gravity and emotional falling reactions | In development |
| v1.3 | Cinematic work mode | Planned |
| v1.4 | Productivity and focus features | Planned |
| v2.0 | Multiple characters and advanced customization | Planned |

---

## 🗺️ Development Roadmap

### v1.0 — Desktop Companion

- [x] Native macOS desktop overlay
- [x] Procedural panda character
- [x] Autonomous behaviour engine
- [x] Character animations
- [x] Mouse interactions
- [x] Drag-and-drop gravity
- [x] Menu bar controls
- [x] Persistent settings

### v1.1 — Interactive Feeding

- [x] Right-click interaction menu
- [x] Chilli feeding
- [x] Popcorn feeding
- [x] Bamboo-stick feeding
- [x] Food-specific reactions

### v1.2 — Window Interaction

- [x] Window tracking foundation
- [x] Window-edge snapping
- [x] Window movement tracking
- [x] Feeding while perched
- [ ] Finalize magnetic snapping
- [ ] Finalize background window detection
- [ ] Fix sleep-related window physics
- [ ] Improve randomized movement
- [ ] Height-based falling reactions
- [ ] Crying and tear animations
- [ ] Innocent facial expressions
- [ ] Sitting with dangling legs
- [ ] Complete regression testing

### v1.3 — Cinematic Work Mode

Bamboo will become your little working companion.

- [ ] Put on spectacles
- [ ] Bring a laptop onto the screen
- [ ] Drag a miniature work desk into position
- [ ] Bring a chair
- [ ] Put on headphones
- [ ] Sit and type on the laptop
- [ ] Serious working expressions
- [ ] Animated work-mode exit sequence

### v1.4 — Productivity Companion

- [ ] Pomodoro timer
- [ ] Water reminders
- [ ] Break reminders
- [ ] Stretch reminders
- [ ] Focus mode
- [ ] Study sessions
- [ ] Launch at login
- [ ] Sound effects
- [ ] Dedicated settings window

### v2.0 — Expanded DeskBuddy Universe

- [ ] Cat companion
- [ ] Dragon companion
- [ ] Robot companion
- [ ] Penguin companion
- [ ] Character selection
- [ ] Outfits and accessories
- [ ] Unlockable animations
- [ ] Mini-games
- [ ] Seasonal events
- [ ] Advanced multi-monitor roaming

---

## 🔒 Privacy

DeskBuddy is designed to operate locally on your Mac.

- No analytics.
- No advertising.
- No cloud account requirement.
- No keystroke monitoring.
- No collection of personal information.
- No capture of application window contents.
- Local settings storage.

Window interaction uses macOS window metadata, including window identifiers, positions and dimensions, to detect supporting surfaces.

Mouse position is used for character interaction, eye tracking and click-through behaviour.

---

## ⚠️ Known Limitations

- Currently supports one character: Bamboo the panda.
- Window perching is experimental.
- Window occlusion and falling reactions are being refined.
- Advanced multi-monitor roaming is not yet available.
- Sound effects and dedicated settings UI are planned.
- Compatibility across all supported macOS versions and hardware configurations has not been fully verified.

---

## 🌱 Project Philosophy

DeskBuddy combines native macOS development, procedural animation, state-driven behaviour and software quality engineering to create an expressive desktop companion.

The project is developed incrementally, with an emphasis on maintainable architecture, interactive experiences and regression testing.

---

## 👨‍💻 Developer

**Gaurav Bhardwaj**

Software Quality Assurance | Automation Engineering | Software Development

GitHub: [GauravBhardwaj4](https://github.com/GauravBhardwaj4)

---

**A little companion. A little personality. A little happiness on your desktop.**

🐼 Made with Swift and curiosity.
