# Klick (Apple Native — macOS & iOS) ⌨️

> Native Swift, SwiftUI, AppKit, and CoreAudio mechanical keyboard acoustic studio for Apple platforms.

---

## ✨ Features

- **Global Keystroke Audio (macOS)**: Runs in the background across all apps with zero-lag CoreAudio playback, including modifier keys.
- **48 Mechanical Switch Profiles**:
  - *Signature*: Ivory Cream, Sacred Thock, Smoked Ink, Tidal Teal, Merino, Alabaster, Storm Bar, Classic '87, Cloud Dome, Azure Leaf, Cobalt Click, Cocoa Bump.
  - *Linear*: Mochi, Slate, Dewdrop, Carbon, Satin, Ceramic, Caramel, Basalt, Emerald, Loom, Frost, Fern, Chopin.
  - *Tactile*: Mahogany, Soda Pop, Shortbread, Granite, Lynx, Espresso, Nimbus, Cinder.
  - *Clicky*: Spark, Stiletto, Morse, Underwood, Clockwork, Beamspring, Songbird, Solenoid.
  - *Playful*: Cabinet, Ripple, Chiptune, Xylophone, Airpop, Blaster, Mbira.
- **2D Tone Pad**: Real-time acoustic EQ shaping between *Bright / Warm* and *Thock / Clack*.
- **Custom Switches & Per-Key Sounds**: Stored in `~/.klick/custom/`.
- **Themes & Launch at Login**: Seven colour themes and native Login Items / LaunchAgent support.

---

## 🚀 Building & Running (macOS)

Requires Xcode (with `SwiftUIMacros` support):

```bash
# Compile release binary and install to /Applications/Klick.app
./install.sh
```

Or build directly with SwiftPM:

```bash
swift build -c release
```

CLI helper:

```bash
./bin/klick {start|stop|restart|status|list}
```
