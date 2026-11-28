<p align="center">
  <img src="media/hero-banner.png" alt="LookAway — Calm Eye-Rest Reminders for macOS" width="100%" />
</p>

<h1 align="center">LookAway</h1>
<p align="center">
  <strong>A calm, native macOS Liquid Glass pill that reminds you to look away and blink 20 times every 20 minutes.</strong>
</p>

<p align="center">
  <a href="#download--install">Download</a> •
  <a href="#how-it-works">How It Works</a> •
  <a href="PRESS_RELEASE.md">Press Release</a> •
  <a href="#build-from-source">Build from Source</a>
</p>

---

### Why LookAway?

When staring at a screen, your blink rate drops by **50–66%**—leading to dry eyes, headaches, and long-term eye fatigue. LookAway makes the ophthalmologist-recommended **20-20-20 rule** effortless with a translucent macOS pill that unfolds right below your notch without stealing focus.

<p align="center">
  <img src="media/widget-render.png" alt="LookAway Liquid Glass Pill in Action" width="90%" />
</p>

---

### How It Works

<p align="center">
  <img src="media/feature-rhythm.png" alt="20m Focus, 5s Breathe, 20 Blinks" width="90%" />
</p>

1. **20 Minutes of Focus** — Quietly counts down in your menu bar (choose from **Eye**, **Cloud**, **Sparkles**, **Leaf**, **Minimal Dot**, or **Timer Only**).
2. **5 Seconds to Breathe** — A translucent Liquid Glass pill unfolds from the top of your screen, gently pulsating *"Look away..."* so you can shift your gaze into the distance.
3. **20 Guided Blinks (1 per second)** — A soft, low-frequency **220 Hz** audio pulse paces 20 full blinks so you don't even have to look back at your screen. Toggle sound right on the pill anytime.

> 🎬 **Watch the zoomed-in demo:** [media/LookAway-Demo.mp4](media/LookAway-Demo.mp4)

---

### Built for Performance

- **177 KB** stripped native Apple Silicon (`arm64`) binary
- **Zero idle GPU/glass overhead** — frees the Liquid Glass panel backing store between breaks
- **Zero idle audio overhead** — shuts down `AVAudioEngine` immediately after each break
- **Sleep/Wake aware** — automatically resets when you open your MacBook lid
- **100% private & offline** — no analytics, no network access, no tracking

---

### Download & Install

1. Download **`LookAway-1.0.dmg`** from the [Releases](../../releases) page.
2. Open the DMG and drag **LookAway.app** into your **Applications** folder.
3. Launch **LookAway** — look for the icon in your top-right menu bar.
   > **First launch note:** Because this free build isn't Apple-notarized, macOS may show an "unidentified developer" prompt once. Right-click **LookAway.app → Open** (or go to **System Settings → Privacy & Security → Open Anyway**).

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
