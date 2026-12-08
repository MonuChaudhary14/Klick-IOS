<div align="center">

<img src="assets/icon.png" alt="Klick app icon" width="128" height="128" />

# Klick

### The mechanical keyboard sound studio for your Mac

Every keystroke, in every app, sounds like a hand-tuned mechanical switch. Zero lag. Native. Lives in your menu bar.

[![Latest Release](https://img.shields.io/github/v/release/MonuChaudhary14/Klick-IOS?style=for-the-badge&color=8B5CF6&label=Release)](https://github.com/MonuChaudhary14/Klick-IOS/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/MonuChaudhary14/Klick-IOS/total?style=for-the-badge&color=10B981)](https://github.com/MonuChaudhary14/Klick-IOS/releases)
[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-111111?style=for-the-badge&logo=apple&logoColor=white)](#-requirements)
[![Swift 6](https://img.shields.io/badge/Swift-6.0-F05138?style=for-the-badge&logo=swift&logoColor=white)](https://swift.org)
[![CI](https://img.shields.io/github/actions/workflow/status/MonuChaudhary14/Klick-IOS/ci.yml?style=for-the-badge&label=CI)](https://github.com/MonuChaudhary14/Klick-IOS/actions)

<a href="https://github.com/MonuChaudhary14/Klick-IOS/releases/latest/download/Klick.dmg">
  <img src="https://img.shields.io/badge/⬇%20Download%20Klick.dmg-Signed%20%26%20Notarized-8B5CF6?style=for-the-badge&labelColor=1F1F1F" alt="Download Klick.dmg" height="42" />
</a>

<br /><br />

[Features](#-features) · [Switches](#-55-built-in-switches) · [Install](#-installation) · [Setup](#-first-launch) · [User Guide](#-user-guide) · [CLI](#-command-line-helper)

<br />

<img src="assets/screenshots/studio-main.png" alt="Klick Studio — Paper (light) theme" width="900" />

</div>

---

## ✨ Features

<table>
<tr>
<td width="50%" valign="top">

### ⚡ Zero-lag global audio
CoreAudio playback for every key-down, key-up and modifier, across every macOS app.

</td>
<td width="50%" valign="top">

### 🎹 55 switch profiles
Signature, Linear, Tactile, Clicky and Playful voices, each tuned and ready to go.

</td>
</tr>
<tr>
<td valign="top">

### 🎛️ Real-time 3-band EQ
Sculpt **Thock** (240 Hz), **Body** (1.2 kHz) and **Clack** (3.8 kHz), or tap a preset: Deep, Warm, Flat, Crisp, Bright.

</td>
<td valign="top">

### 🎧 Spatial stereo
Keys pan left-to-right by their physical position on the keyboard. Optional key-release sounds, too.

</td>
</tr>
<tr>
<td valign="top">

### 🎵 Custom sounds and per-key mapping
Import your own recordings as full switch profiles, or give individual keys their own sound on an interactive keyboard map.

</td>
<td valign="top">

### 🎨 7 colour themes
Plum, Midnight, Forest, Ember, Graphite, Rose, and Paper (light).

</td>
</tr>
<tr>
<td colspan="2" valign="top">

### 🪶 Lightweight menu bar utility
No Dock icon, no clutter. Lives in your menu bar as `⌨️ <Switch>`, with native Launch at Login support.

</td>
</tr>
</table>

---

## 📸 Screenshots

<div align="center">

| Dark theme (Plum) | Theme picker |
| :---: | :---: |
| <img src="assets/screenshots/studio-dark.png" alt="Klick Studio in the dark Plum theme" /> | <img src="assets/screenshots/themes-popover.png" alt="Klick theme picker" /> |

**Custom sounds and per-key mapping**

<img src="assets/screenshots/custom-sounds.png" alt="Klick custom sounds and per-key mapping" width="800" />

</div>

---

## 🎹 55 Built-In Switches

| Family | Count | Switches |
| :--- | :---: | :--- |
| ⭐ **Signature** | 14 | Silent · Ivory Cream · Sacred Thock · Smoked Ink · Tidal Teal · Merino · Alabaster · Storm Bar · Classic '87 · Cloud Dome · Azure Leaf · Cobalt Click · Cocoa Bump · Lo-Fi Tape |
| 🧈 **Linear** | 14 | Mochi · Slate · Dewdrop · Carbon · Satin · Ceramic · Caramel · Basalt · Emerald · Loom · Frost · Fern · Chopin · Matcha |
| 🪨 **Tactile** | 9 | Mahogany · Soda Pop · Shortbread · Granite · Lynx · Espresso · Nimbus · Cinder · Amber |
| 🔔 **Clicky** | 10 | Spark · Stiletto · Morse · Underwood · Clockwork · Beamspring · Songbird · Solenoid · Jade Click · Cyber '99 |
| 🎈 **Playful** | 8 | Cabinet · Ripple · Chiptune · Xylophone · Airpop · Blaster · Mbira · Bamboo |

> [!TIP]
> Want only your own per-key sounds? Pair them with the built-in **Silent** switch.

---

## ⬇️ Installation

### 📋 Requirements

| | |
| :--- | :--- |
| **OS** | macOS 13 Ventura or later |
| **Build from source** | Xcode 16+ or a Swift 6.0+ toolchain |

### Option 1: Download the app (recommended)

1. Download the latest **[`Klick.dmg`](https://github.com/MonuChaudhary14/Klick-IOS/releases/latest)**.
2. Open it and drag **Klick.app** into **Applications**.
3. Launch **Klick** from Applications or Spotlight.

> [!NOTE]
> Klick is signed and notarized with an Apple Developer ID, so it opens without Gatekeeper warnings.

### Option 2: Build from source

```bash
git clone https://github.com/MonuChaudhary14/Klick-IOS.git
cd Klick-IOS
swift build -c release

# Run from the repo root so Klick finds the bundled sounds/ folder
./.build/release/Klick
```

<details>
<summary><b>Optional: package it as <code>/Applications/Klick.app</code></b></summary>

<br />

A standalone `.app` bundle works with Spotlight and `./bin/klick`:

```bash
mkdir -p /Applications/Klick.app/Contents/{MacOS,Resources}
cp .build/release/Klick /Applications/Klick.app/Contents/MacOS/Klick
cp -R sounds /Applications/Klick.app/Contents/Resources/sounds
cp AppIcon.icns /Applications/Klick.app/Contents/Resources/AppIcon.icns
codesign --force --deep --sign - /Applications/Klick.app
```

</details>

---

## 🔐 First Launch

Klick plays sounds while you type in *any* app, so macOS needs you to grant **Accessibility** permission once.

```
⌨️ Menu bar icon  →  Open Settings  →  Enable "Klick"  →  Verify  →  Start typing 🎉
```

1. Click the **⌨️** icon in the menu bar to open Klick Studio.
2. In the Accessibility banner, click **Open Settings** (or go to **System Settings → Privacy & Security → Accessibility**).
3. Turn on the toggle next to **Klick**.
4. Back in Klick, click **Verify**.

---

## 📖 User Guide

<details open>
<summary><b>🖱️ Menu bar controls</b></summary>

<br />

**Left-click** `⌨️ <Switch>` to show or hide Klick Studio. **Right-click** it for quick actions:

| Action | Shortcut |
| :--- | :---: |
| Open Klick Window | <kbd>⌘</kbd> <kbd>O</kbd> |
| Sound: Enabled / Muted | <kbd>⌘</kbd> <kbd>M</kbd> |
| Launch at Login: Enabled / Disabled | <kbd>⌘</kbd> <kbd>L</kbd> |
| Quit Klick | <kbd>⌘</kbd> <kbd>Q</kbd> |

</details>

<details>
<summary><b>🔍 Choosing and testing switches</b></summary>

<br />

- **Category tabs:** filter by All, Signature, Linear, Tactile, Clicky, Playful, or Custom.
- **Search:** the search bar above the switch grid matches name, feel, or description.
- **Live test box:** type in the field at the bottom to hear switch and EQ changes instantly.

</details>

<details>
<summary><b>🎛️ Shaping your sound</b></summary>

<br />

| Control | What it does |
| :--- | :--- |
| **3-band EQ** | Boost or cut Thock (240 Hz), Body (1.2 kHz), and Clack (3.8 kHz), or pick Deep, Warm, Flat, Crisp, or Bright |
| **Volume** | Output level from 0% to 100%; **Sound On** in the top-right mutes everything |
| **Key-Up** | Distinct key-release sounds on or off |
| **Spatial** | Stereo panning by key position (left keys sound left, right keys sound right) |
| **Start at Login** | Launch Klick automatically when you log in |

</details>

<details>
<summary><b>🎵 Custom sounds and per-key mapping</b></summary>

<br />

Click **Custom Sounds** in the bottom-right corner.

**Key Sounds tab**
1. Select one or more keys by clicking the on-screen keyboard or pressing physical keys.
2. Click **New Sound from File…** to import audio (trimmed to 3 seconds), or choose from **Use Existing**.
3. Toggle, **Rename**, **Select Keys**, or **Delete** sounds in the list below.

**Custom Switches tab**
- Import your own recordings to build full switch profiles. They appear under the **Custom** tab in the main studio.

</details>

<details>
<summary><b>🎨 Changing themes</b></summary>

<br />

Click the round theme swatch next to **Sound On** and pick one of:

🟣 Plum &nbsp;·&nbsp; 🌌 Midnight &nbsp;·&nbsp; 🌲 Forest &nbsp;·&nbsp; 🔥 Ember &nbsp;·&nbsp; ⚫ Graphite &nbsp;·&nbsp; 🌹 Rose &nbsp;·&nbsp; 📄 Paper

</details>

---

## 💻 Command-Line Helper

With `Klick.app` in `/Applications` (or pointed to by `KLICK_APP=/path/to/Klick.app`):

```bash
./bin/klick start     # Launch Klick in the menu bar
./bin/klick stop      # Stop Klick
./bin/klick restart   # Restart Klick
./bin/klick status    # Show running status and print config.json
./bin/klick list      # List built-in switch IDs
```

### 📁 File locations

| What | Where |
| :--- | :--- |
| Configuration | `~/.klick/config.json` |
| Custom switches and per-key sounds | `~/.klick/custom/` |
| Runtime log | `/tmp/klick.log` |

---

## 🛠️ Built With

<p>
  <img src="https://img.shields.io/badge/Swift-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift" />
  <img src="https://img.shields.io/badge/SwiftUI-0A84FF?style=flat-square&logo=swift&logoColor=white" alt="SwiftUI" />
  <img src="https://img.shields.io/badge/AppKit-555555?style=flat-square&logo=apple&logoColor=white" alt="AppKit" />
  <img src="https://img.shields.io/badge/CoreAudio-111111?style=flat-square&logo=apple&logoColor=white" alt="CoreAudio" />
</p>

---

<div align="center">

Made with ⌨️ and a lot of clacking.

If Klick makes your typing sound better, consider giving it a ⭐

</div>
