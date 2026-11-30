<p align="center">
  <img src="media/hero-banner.png" alt="LookAway — Calm Eye-Rest Reminders for macOS" width="100%" />
</p>

<h1 align="center">LookAway v2.0</h1>
<p align="center">
  <strong>A calm, native macOS Liquid Glass pill that unfolds below your notch every 20 minutes—giving you 5 seconds to breathe and softly pacing 20 full blinks.</strong>
</p>

<p align="center">
  <a href="https://github.com/itsursid-design/LookAway/releases/download/v2.0/LookAway-v2.dmg"><strong>⬇ Download LookAway-v2.dmg</strong></a> •
  <a href="#in-motion">Demo Video</a> •
  <a href="#3-liquid-glass-styles">3 Styles</a> •
  <a href="#how-it-works">How It Works</a> •
  <a href="PRESS_RELEASE.md">Press Release</a> •
  <a href="#build-from-source">Build from Source</a>
</p>

---

### In Motion

Watch LookAway v2.0 in action — centered menu bar popover, all **3 unified light Liquid Glass styles**, glassy start chimes, and gentle **220 Hz** blink-pacing tones *(unmute the player to hear the audio cues)*:

https://github.com/user-attachments/assets/e2d4eaea-da5a-4cdd-91a4-da11c0e3b6e8

---

### 3 Liquid Glass Styles

No full-screen lockouts and no jarring popups stealing keyboard focus. Pick the exact presence that fits your workspace right from the menu bar popover — all three styles share a unified luminous **Liquid Glass** surface so whatever you're reading stays softly visible behind it.

<p align="center">
  <img src="media/v2-style-compact.png" alt="LookAway v2.0 — Compact Pill Liquid Glass" width="94%" />
  <br />
  <sub><strong>01 · Compact Pill</strong> — Minimal floating capsule right under your notch</sub>
</p>

<table>
  <tr>
    <td align="center" width="50%">
      <img src="media/v2-style-large.png" alt="LookAway v2.0 — Large Pill Liquid Glass" width="100%" />
      <br />
      <sub><strong>02 · Large Pill</strong> — Bigger countdown ring &amp; controls</sub>
    </td>
    <td align="center" width="50%">
      <img src="media/v2-style-notch.png" alt="LookAway v2.0 — Expanded Notch Liquid Glass" width="100%" />
      <br />
      <sub><strong>03 · Expanded Notch</strong> — Flush translucent Liquid Glass</sub>
    </td>
  </tr>
</table>

---

### Centered Menu Bar Popover

Click the menu bar icon to switch styles visually, customize work intervals (`10 min` – `1 hour`), break duration (`20s` / `25s` / `30s`), menu bar icon style, and toggle `Advanced ›` settings like Launch at Login and blink pacing audio.

<p align="center">
  <img src="media/v2-popover.png" alt="LookAway v2.0 — Centered Menu Bar Popover" width="90%" />
</p>

---

### How It Works

When staring at a screen, your blink rate drops by **50–66%**—leading to dry eyes, headaches, and long-term eye fatigue. LookAway pairs the ophthalmologist-recommended **20-20-20 rule** with intentional blink pacing so you don't even have to peek back at your screen.

<table>
  <tr>
    <td align="center" width="33%">
      <img src="media/rhythm-focus.png" alt="Step 01 — 20 Minutes of Focus" width="100%" />
      <br />
      <strong>01 · 20 Minutes of Focus</strong>
      <br />
      <sub>Quietly counts down in your menu bar. Pick from Eye, Cloud, Sparkles, Leaf, Minimal Dot, or Timer Only, and set intervals from 10m to 1h.</sub>
    </td>
    <td align="center" width="33%">
      <img src="media/rhythm-breathe.png" alt="Step 02 — 5 Seconds to Breathe" width="100%" />
      <br />
      <strong>02 · 5 Seconds to Breathe</strong>
      <br />
      <sub>The translucent Liquid Glass pill unfolds from the top of your screen, gently pulsating <em>"Look away..."</em> while you shift your gaze into the distance.</sub>
    </td>
    <td align="center" width="33%">
      <img src="media/rhythm-blink.png" alt="Step 03 — 20 Guided Blinks" width="100%" />
      <br />
      <strong>03 · 20 Guided Blinks</strong>
      <br />
      <sub>An optional ultra-soft <strong>220 Hz</strong> tone paces 1 full blink per second, refreshing your tear film without looking back at your screen.</sub>
    </td>
  </tr>
</table>

---

### Built for Performance (v2.0)

- **3 Unified Light Liquid Glass Styles** — switch visually between **Compact Pill**, **Large Pill**, and **Expanded Notch** right from the centered menu bar popover
- **Multi-Display Support** — appears simultaneously across all connected screens
- **Flexible Work Intervals** — customize from **10 minutes up to 1 hour** (in 5-minute steps, plus a `10s Demo` mode)
- **Launch at Login + Sleep/Wake Aware** — starts cleanly on boot and automatically resets your timer when your display sleeps or you open your MacBook lid
- **Featherlight Native Swift** — stripped native Apple Silicon (`arm64`) binary with zero Electron or web-view bloat
- **Zero Idle GPU or Audio Overhead** — frees the Liquid Glass panel backing store between breaks and runs background-queued `AVAudioEngine` with drift-free 20-blink sync
- **100% Private & Offline** — zero analytics, zero network permissions, zero tracking

---

### Download & Install

1. Download **[`LookAway-v2.dmg`](https://github.com/itsursid-design/LookAway/releases/download/v2.0/LookAway-v2.dmg)** (or visit the [Releases](../../releases) page).
2. Open the DMG and drag **LookAway.app** into your **Applications** folder.
3. Launch **LookAway** — look for the icon in your top-right menu bar.
   > **First launch note (macOS Sequoia / Tahoe):** Because this free build isn't Apple-notarized, macOS may show an *"is damaged"* or *"unidentified developer"* alert once. Open Terminal and run:
   > ```bash
   > xattr -cr /Applications/LookAway.app && open /Applications/LookAway.app
   > ```

---

### Build from Source

```bash
git clone https://github.com/itsursid-design/LookAway.git
cd LookAway
./build_app.sh
open LookAway.app
```

Or open `LookAway.xcodeproj` in **Xcode 16+** and press `⌘R`.

---

<p align="center">
  <sub>© 2027 Siddharth Kumar</sub>
</p>
