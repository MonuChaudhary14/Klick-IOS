# Klick ⌨️

> Native macOS mechanical keyboard acoustic studio built with Swift, SwiftUI, AppKit, and CoreAudio.

Klick runs quietly in your Mac's menu bar and plays zero-lag, spatially panned mechanical switch sounds for every keystroke across all apps—complete with a 3-band EQ, 55 built-in switch profiles, custom sound mapping, and 7 colour themes.

![Klick Studio — Light Theme](assets/screenshots/studio-main.png)

---

## 📸 Screenshots

| Dark Theme (`Plum`) | Theme Picker |
| :---: | :---: |
| ![Klick Studio Dark](assets/screenshots/studio-dark.png) | ![Klick Theme Picker](assets/screenshots/themes-popover.png) |

| Custom Sounds & Per-Key Mapping |
| :---: |
| ![Klick Custom Sounds](assets/screenshots/custom-sounds.png) |

---

## ✨ Features

- **Global Keystroke Audio**: Zero-lag CoreAudio playback across every macOS app, supporting key-down, key-up, and modifier keys.
- **55 Built-In Switch Profiles**:
  - **Signature (14)**: Silent, Ivory Cream, Sacred Thock, Smoked Ink, Tidal Teal, Merino, Alabaster, Storm Bar, Classic '87, Cloud Dome, Azure Leaf, Cobalt Click, Cocoa Bump, Lo-Fi Tape.
  - **Linear (14)**: Mochi, Slate, Dewdrop, Carbon, Satin, Ceramic, Caramel, Basalt, Emerald, Loom, Frost, Fern, Chopin, Matcha.
  - **Tactile (9)**: Mahogany, Soda Pop, Shortbread, Granite, Lynx, Espresso, Nimbus, Cinder, Amber.
  - **Clicky (10)**: Spark, Stiletto, Morse, Underwood, Clockwork, Beamspring, Songbird, Solenoid, Jade Click, Cyber '99.
  - **Playful (8)**: Cabinet, Ripple, Chiptune, Xylophone, Airpop, Blaster, Mbira, Bamboo.
- **Real-Time 3-Band EQ (Tone Control)**: Sculpt your sound with **Thock** (`240 Hz`), **Body** (`1.2 kHz`), and **Clack** (`3.8 kHz`) sliders, or pick instant presets (**Deep**, **Warm**, **Flat**, **Crisp**, **Bright**).
- **Spatial Stereo & Key-Up**: Optional stereo panning based on each key's physical position on the keyboard, plus independent key-release sounds.
- **Custom Sounds & Per-Key Mapping**: Import your own audio files to create custom switch profiles or assign unique sounds to individual keys using an interactive keyboard map.
- **7 Colour Themes**: **Plum**, **Midnight**, **Forest**, **Ember**, **Graphite**, **Rose**, and **Paper** (light mode).
- **Menu Bar Utility & Launch at Login**: Lives in the macOS menu bar (`⌨️ <Switch>`) with optional native Login Item support.

---

## ⬇️ Download & Installation

### Requirements
- **macOS 13 (Ventura)** or later
- If building from source: **Xcode 16+** or **Swift 6.0+** toolchain

### Option 1: Download Pre-built Release (Recommended)
1. Go to the [GitHub Releases](https://github.com/MonuChaudhary14/Klick-IOS/releases) page and download the latest `Klick.zip` (or `Klick.app`) release archive.
2. Unzip the archive and drag `Klick.app` into your `/Applications` folder.
3. Open **Klick** from `/Applications` or Spotlight.
   > **Note on Gatekeeper**: If macOS warns that the app is from an unidentified developer, right-click `Klick.app` → **Open**, or run:
   > ```bash
   > xattr -cr /Applications/Klick.app
   > ```

### Option 2: Build from Source
Clone the repository and compile a release binary with Swift Package Manager:

```bash
git clone https://github.com/MonuChaudhary14/Klick-IOS.git
cd Klick-IOS
swift build -c release
```

Run Klick directly from the repository root (so it finds the bundled `sounds/` directory):

```bash
./.build/release/Klick
```

<details>
<summary>Optional: Package into <code>/Applications/Klick.app</code></summary>

If you want a standalone `.app` bundle for Spotlight and `./bin/klick`:

```bash
mkdir -p /Applications/Klick.app/Contents/{MacOS,Resources}
cp .build/release/Klick /Applications/Klick.app/Contents/MacOS/Klick
cp -R sounds /Applications/Klick.app/Contents/Resources/sounds
cp AppIcon.icns /Applications/Klick.app/Contents/Resources/AppIcon.icns
codesign --force --deep --sign - /Applications/Klick.app
```

</details>

---

## 🔐 First-Time Setup (Accessibility Permission)

Because Klick plays sounds while you type in *any* application, macOS requires **Accessibility** permission to monitor global keystrokes:

1. Click the **`⌨️`** icon in your macOS top menu bar to open the Klick Studio window.
2. If you see the Accessibility banner at the top, click **Open Settings** (or go to **System Settings → Privacy & Security → Accessibility**).
3. Enable the toggle next to **Klick**.
4. Return to Klick and click **Verify**—you're ready to type!

---

## 📖 Full User Guide

### 1. Menu Bar Controls
Klick runs as a lightweight menu bar utility without cluttering your Dock:
- **Left-click** the `⌨️ <Switch>` menu bar item to show or hide the Klick Studio window.
- **Right-click** the menu bar item for quick actions:
  - **Open Klick Window** (`⌘O`)
  - **Sound: Enabled / Muted** (`⌘M`)
  - **Launch at Login: Enabled / Disabled** (`⌘L`)
  - **Quit Klick** (`⌘Q`)

### 2. Choosing & Testing Switches
- **Category Tabs**: Filter switches by **All**, **Signature**, **Linear**, **Tactile**, **Clicky**, **Playful**, or **Custom**.
- **Search**: Use the search bar at the top right of the switch grid to find a switch by name, feel, or description.
- **Live Test Box**: Click the text field at the bottom (*"Type here to test mechanical acoustic feedback in real time..."*) to audition switches and EQ tweaks immediately.

### 3. Shaping Your Sound (Tone Control & Toggles)
On the right panel:
- **3-Band EQ**: Drag **Thock** (`240 Hz`), **Body** (`1.2 kHz`), and **Clack** (`3.8 kHz`) to boost or cut frequencies in real time, or click a preset (**Deep**, **Warm**, **Flat**, **Crisp**, **Bright**).
- **Volume**: Adjust overall output level (`0%` – `100%`) or mute globally with the **Sound On** button in the top-right corner.
- **Key-Up**: Toggle distinct key-release sounds on or off.
- **Spatial**: Toggle stereo panning so left-side keys sound slightly left and right-side keys sound slightly right.
- **Start at Login**: Toggle automatic launch when you log in to macOS.

### 4. Custom Sounds & Per-Key Mapping
Click **Custom Sounds** in the bottom-right corner to open the Custom Sounds studio:
- **Key Sounds Tab**:
  1. Click keys on the interactive keyboard (or press physical keys on your keyboard) to select one or more keys.
  2. Click **New Sound from File...** to import an audio file (trimmed/decoded up to 3 seconds), or pick an existing sound from **Use Existing**.
  3. Toggle individual key sounds on/off, **Rename**, **Select Keys**, or **Delete** them in the list below.
  4. Tip: Pair per-key sounds with the built-in **Silent** switch if you only want your custom key sounds to play.
- **Custom Switches Tab**:
  - Import your own recordings to build full switch profiles, which then appear under the **Custom** tab in the main studio.

### 5. Changing Themes
Click the circular theme swatch button next to **Sound On** in the top-right bar to switch between **Plum**, **Midnight**, **Forest**, **Ember**, **Graphite**, **Rose**, and **Paper**.

### 6. CLI Helper & File Locations
If `Klick.app` is installed at `/Applications/Klick.app` (or set via `KLICK_APP=/path/to/Klick.app`), you can manage it from the terminal:

```bash
./bin/klick start     # Launch Klick in the menu bar
./bin/klick stop      # Stop Klick
./bin/klick restart   # Restart Klick
./bin/klick status    # Check running status and print config.json
./bin/klick list      # List built-in switch IDs
```

**Data & Logs**:
- Configuration: `~/.klick/config.json`
- Custom switches & per-key sounds: `~/.klick/custom/`
- Runtime log: `/tmp/klick.log`
