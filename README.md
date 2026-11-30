<div align="center">

[![Читать на русском](https://img.shields.io/badge/🇷🇺_Читать_на_русском-README.ru.md-2563eb?style=for-the-badge)](./README.ru.md)

# OBS Recording Panel

**Minimalist KDE Plasma 6 panel widget for monitoring and controlling OBS Studio recordings over OBS WebSocket 5.**

[![Release](https://img.shields.io/github/v/release/vlw/obs-recording-panel?style=for-the-badge&logo=github&color=2ea043)](https://github.com/vlw/obs-recording-panel/releases/latest)
[![Build](https://img.shields.io/github/actions/workflow/status/vlw/obs-recording-panel/release.yml?style=for-the-badge&label=Build&logo=githubactions&logoColor=white)](https://github.com/vlw/obs-recording-panel/actions/workflows/release.yml)
[![KDE Plasma](https://img.shields.io/badge/KDE_Plasma-6.6%2B_(6.8.3)-1d99f3?style=for-the-badge&logo=kdeplasma&logoColor=white)](#-compatibility)
[![KDE neon](https://img.shields.io/badge/Tested_on-KDE_neon_24.04-008080?style=for-the-badge&logo=kde&logoColor=white)](#-compatibility)
[![OBS WebSocket](https://img.shields.io/badge/OBS_WebSocket-v5-302e31?style=for-the-badge&logo=obsstudio&logoColor=white)](https://github.com/obsproject/obs-websocket)

[![Views](https://hits.sh/github.com/vlw/obs-recording-panel.svg?style=for-the-badge&label=Views&color=0e75b6)](https://hits.sh/github.com/vlw/obs-recording-panel/)
[![Downloads](https://img.shields.io/github/downloads/vlw/obs-recording-panel/total?style=for-the-badge&color=6e40c9)](https://github.com/vlw/obs-recording-panel/releases)
[![Stars](https://img.shields.io/github/stars/vlw/obs-recording-panel?style=for-the-badge&color=f59e0b)](https://github.com/vlw/obs-recording-panel/stargazers)
[![License](https://img.shields.io/github/license/vlw/obs-recording-panel?style=for-the-badge&color=64748b)](./LICENSE)

<br/>

<img src="./assets/preview.png" alt="OBS Recording Panel in KDE Plasma 6 panel with hover tooltip" width="100%" />

</div>

---

## 🖼️ States & Themes

<p align="center">
  <img src="./assets/preview-states.png" alt="Widget states and 3 Hz OBS freeze detector" width="100%" />
</p>
<p align="center">
  <img src="./assets/preview-themes.png" alt="KDE Breeze Dark and Breeze Light theme adaptation" width="100%" />
</p>

---

## ✨ Features

- **Dual compact timers** — elapsed OBS recording duration on top (red indicator while recording, orange pause bars when paused) and remaining time toward a configurable goal (default: `480 min` / `8 hours`) on the bottom.
- **Smart formatting & live ETA** — displays `MM:SS` under 60 seconds and `HH:MM` from 60 seconds onward; hovering reveals exact `HH:MM:SS` values and the projected local finish time (automatically shifts while paused).
- **Pause & Resume control** — toggle recording pause directly from the KDE panel (active only during recording; pauses do not consume remaining target time).
- **OBS Microphone toggle** — mute/unmute a chosen OBS audio input directly from the panel, with a 1 Hz blinking red dot while unmuted.
- **Visual threshold warnings** — remaining time turns amber near your configured warning threshold and red at `00:00` (never stops OBS automatically).
- **Freeze & unresponsive OBS detector** — if OBS reports active recording while its recording clock stops advancing (≥ 5 s), or if a Pause/Resume/Microphone click fails to take effect within 1 s, the recording dot is replaced by a large **3 Hz blinking yellow warning triangle (`⚠`)**, the affected button flashes yellow, and the tooltip warns that OBS is frozen instead of showing a misleading ETA.
- **Auto-reconnect & low overhead** — pure QML/JS with direct OBS WebSocket v5 (`SHA-256` auth), no background daemons, supports both horizontal and vertical Plasma panels.

---

## 🖥️ Compatibility

> [!NOTE]
> Designed for the **latest KDE Plasma 6 releases**.
> Tested and verified on **KDE neon 24.04 (User Edition)** with **KDE Plasma 6.8.3** (KDE Frameworks 6.32.0, Qt 6.12.0, Wayland), and compatible with **KDE Plasma 6.6+**.

| Component | Requirement / Tested |
| --- | --- |
| **KDE Plasma** | `6.6+` (verified on `6.8.3`) |
| **OS (tested)** | KDE neon 24.04 (`noble`, Wayland) |
| **OBS Studio** | Any version with built-in **OBS WebSocket 5** (`Tools → WebSocket Server Settings`) |
| **QML Runtime** | `QtWebSockets` (`qml6-module-qtwebsockets` on Debian/Ubuntu/KDE neon) |

---

## 📦 Installation (Linux / KDE Plasma)

### Option 1: Install Verified Release

1. Download `obs-recording-panel-vX.Y.Z.plasmoid` from the [Latest Release](https://github.com/vlw/obs-recording-panel/releases/latest).
2. *(Optional)* Verify the GitHub build provenance attestation and SHA-256 checksum:
   ```bash
   gh attestation verify obs-recording-panel-v1.3.0.plasmoid --repo vlw/obs-recording-panel
   sha256sum -c SHA256SUMS.txt
   ```
3. Install the widget:
   ```bash
   kpackagetool6 --type Plasma/Applet --install obs-recording-panel-v1.3.0.plasmoid
   ```
   To upgrade an existing installation:
   ```bash
   kpackagetool6 --type Plasma/Applet --upgrade obs-recording-panel-v1.3.0.plasmoid
   ```
4. Right-click your KDE panel → **Add Widgets…** → search for **OBS · Запись** and add it to the panel.

### Option 2: Build from Source on Linux

Requires `bash`, `zip`, `python3`, `sha256sum`, and optionally `node` (to run unit tests before packaging).

```bash
git clone https://github.com/vlw/obs-recording-panel.git
cd obs-recording-panel

# Run unit tests and build dist/obs-recording-panel-v<version>.plasmoid + SHA256SUMS.txt
./linux/build.sh

# Or build and install / upgrade directly in KDE Plasma:
./linux/build.sh --install
./linux/build.sh --upgrade
```

> [!TIP]
> On Ubuntu / Debian / KDE neon, make sure the Qt6 WebSockets QML module is installed:
> ```bash
> sudo apt install qml6-module-qtwebsockets
> ```

---

## ⚙️ Configuration

1. In **OBS Studio**, open **Tools → WebSocket Server Settings** and enable **Enable WebSocket server** (default address: `ws://127.0.0.1:4455`).
2. Right-click the widget on your KDE panel → **Configure OBS · Запись…**:
   - **WebSocket URL** (default: `ws://127.0.0.1:4455`)
   - **Password** (stored via standard Plasma applet configuration)
   - **Microphone Input Name** — click **Получить список источников** to fetch inputs directly from OBS and pick your mic
   - **Target Duration** (minutes, default `480`), **Warning Threshold** (minutes, default `15`), **Font Size** (`px`, default `12`)

---

## 🗂️ Repository Structure

```text
.
├── linux/                 # KDE Plasma 6 widget sources, tests, and build script (released)
│   ├── build.sh           # Packages .plasmoid + SHA256SUMS.txt (supports --install / --upgrade)
│   ├── metadata.json      # Plasma/Applet metadata
│   ├── contents/          # QML UI, config schema, OBS WebSocket v5 client & Logic.js
│   └── tests/             # Unit tests (Node.js) and mock WebSocket integration tests (Qt/Python)
├── macos/                 # Experimental native Swift/AppKit menu bar port (macOS 27 / Apple Silicon)
├── assets/                # Widget preview image
└── .github/workflows/     # CI and verified tag-triggered GitHub Releases
```

> **macOS port:** Sources for an experimental Swift/AppKit menu bar version live in [`macos/`](./macos/) (see [`macos/README.md`](./macos/README.md)). Prebuilt GitHub Releases target **Linux / KDE Plasma**.

---

## 🔐 Automated Verified Releases

Pushing a signed semantic version tag (`vX.Y.Z` matching `linux/metadata.json`) automatically triggers [`.github/workflows/release.yml`](./.github/workflows/release.yml), which:

1. Runs the unit test suite (`node linux/tests/check.js`).
2. Verifies the tag matches `linux/metadata.json`.
3. Builds a deterministic `.plasmoid` package via `linux/build.sh` and computes `SHA256SUMS.txt`.
4. Signs a **GitHub Build Provenance Attestation** (`actions/attest-build-provenance`).
5. Publishes the GitHub Release with the `.plasmoid` artifact and checksums attached.

---

## 📄 License

Released under the [MIT License](./LICENSE).
