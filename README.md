<div align="center">

# ✨ ii-p3drovfx for Windows

**A Material 3 Expressive Quickshell desktop — ported from Linux Hyprland to Windows 10/11.**

[![Platform](https://img.shields.io/badge/Platform-Windows%2010%20%2F%2011-0078D4?style=for-the-badge&logo=windows11&logoColor=white)](#installation)
[![UI](https://img.shields.io/badge/Design-Material%203%20Expressive-D0BCFF?style=for-the-badge&logo=materialdesign&logoColor=141218)](#status-overview)
[![Status](https://img.shields.io/badge/Status-Active%20WIP%20(Weekly)-81C995?style=for-the-badge)](#roadmap--contributing)
[![Installer](https://img.shields.io/badge/Installer-M3%20GUI%20.exe-6750A4?style=for-the-badge)](#option-1-material-3-exe-installer-recommended)

<br/>

<img src="https://raw.githubusercontent.com/P3DROVFX/ii-p3drovfx/main/preview.png" alt="ii-p3drovfx Preview" width="88%" />

<sub>*Visual design inspired by [P3DROVFX/ii-p3drovfx](https://github.com/P3DROVFX/ii-p3drovfx) — ported onto [nunreasonable/ii-windows](https://github.com/nunreasonable/ii-windows).*</sub>

</div>

---

## 💌 A Personal Note from the Maker

Hello, traveler! 👋 Welcome to a project that started as a simple *"ooh, that looks cool — I wonder if I can run it on Windows"* thought and promptly escalated into a **month-long personal journey** of trial, error, QML debugging, and celebratory fist pumps every time a single pixel landed in the right spot.

Let's be completely transparent upfront: **I am still new to QML.** Very new. If you open some of these files and find a suspiciously redundant `property`, a slightly dramatic workaround, or a line of code that sits quietly in the corner doing absolutely nothing… I promise it was probably carrying my sanity at 2 AM. My sincere apologies to any experienced Qt/QML engineers reading the source — please be gentle, I'm learning in real time! 😅

I decided to publish this **even though it isn't finished** because I know I'm not the only Windows user staring lovingly at Linux rices and wishing we could have the same Material 3 Expressive vibes without nuking our Windows install. Right now, **the parts that work best are the ones I personally use every single day** — my topbar, Music Mode, theming, weather, and dashboard.

### What happens next?
- 🗓️ **Weekly updates:** I'll be chipping away at this piece by piece on a weekly basis, polishing rough edges and porting more features step by step until we get as close to a **1:1 ratio** as Windows allows.
- 🤝 **Open to help:** If you spot a bug, have a cleaner QML pattern, or know how to wire up a missing Windows backend, **I would genuinely love your help!** Issues, PRs, and friendly code reviews are all welcome.

---

## 📊 Status Overview

| Area | Status | Details |
| :--- | :---: | :--- |
| 🎨 **Matugen Wallpaper Theming** | ✅ Working | Windows `matugen.exe` integration, Material 3 color tokens, and live theme generation. |
| 🏝️ **Material 3 Expressive UI & NabyIsland** | ✅ Working | M3E widgets, morphing shapes, spring animations, and ClearType-friendly typography. |
| ⚙️ **p3drovfx Settings Layout (`settingsP3/`)** | ✅ Working | Full selectable Settings layout alongside the original `ii` and `end4pc` layouts. |
| 📊 **Topbar (`barP3/`)** | ✅ Working | Expressive bar styles (including Neural & Relief widgets), Islands mode, and hover popups. |
| 🧭 **Sidebars & Dock (`dockP3/`)** | ✅ Working | Left sidebar (`sidebarPolicies`), right dashboard (`sidebarDashboard`), and dock. |
| 🎵 **Music / Media Mode (`Alt+T`)** | ✅ Working | Blurred album-art backdrop, WASAPI loopback visualizer, dynamic cover colors, top header Bars, inward squircle Radial wave, and synced lyrics (`BetterLyrics`, `LRCLib`, `lrcmux`, `NetEase`). |
| 🌤️ **Weather Popup** | ✅ Working | Current conditions, sunrise/sunset, precipitation, humidity, **Hourly** bars, and **3-day Forecast** via `wttr.in`. |
| 💻 **Resources Popup (CPU / RAM / Disk)** | ✅ Working | Live CPU %, RAM usage, and **Disk (`C:\`)** real GB and percentage. |
| 📦 **Material 3 GUI Installer** | ✅ Working | Single-file `.exe` per-user installer with bundled fonts, autostart shortcut, and custom `ii` icon. |
| 🔋 **Battery Popup** | 🟡 Partial | Charge % and Charging state work via `UPower`. `Health`, `Input (W)`, and `Cycles` are often hidden by Windows WMI without admin/driver access. |
| 🖥️ **Resources Popup (GPU / Temps)** | 🟡 Partial | Safely shows `0%` / `0°C` (no `NaN`s). Windows doesn't expose native CPU/GPU thermals without a third-party driver (e.g., LibreHardwareMonitor / HWiNFO). |
| 📝 **Extra Lyrics Providers** | 🟡 Partial | `Genius` and `YouTube Music` still reference Linux helper scripts and are skipped on Windows. |
| 🤖 **Left Sidebar AI Chat** | 🟡 Partial | UI renders cleanly; several backend helper methods are still being adapted. |
| 🧰 **Standalone Shell Apps (`apps/*.qml`)** | 🚧 WIP | UIs are bundled in the repo, but shortcuts aren't fully working on Windows yet (currently **`Alt+T` Music Mode** is the working hotkey). |
| 🐧 **Linux-Only Internals** | ❌ Out of Scope | `hyprctl`, Wayland lock screen, Always-On-Display, EasyEffects/PipeWire, `cava` binary, `ii-tools`, Docker daemon, `systemd-resolved`, and `QtMultimedia` camera/video backends. |

---

## 🚀 Installation

### Option 1: Material 3 `.exe` Installer (Recommended)
1. Download **`ii-p3drovfx-windows-setup.exe`** from the [**Releases**](../../releases) page.
2. Run it — **no Administrator rights required** (installs cleanly under `%LOCALAPPDATA%`).
3. Toggle your preferences (**Install bundled fonts**, **Launch on Windows startup**, **Create Desktop shortcut**, **Launch after installation**) and hit **Install**.

### Option 2: Manual Setup
1. Install the base **`ii-windows`** runtime into `%LOCALAPPDATA%\ii-windows\`.
2. Copy `quickshell\ii\` into `%LOCALAPPDATA%\quickshell\ii\`.
3. Install any `.ttf` / `.otf` fonts from `quickshell\ii\assets\fonts\`.
4. Launch the shell:
   ```powershell
   & "$env:LOCALAPPDATA\ii-windows\qsw.exe" -p "$env:LOCALAPPDATA\quickshell\ii\shell.qml"
   ```

---

## ⌨️ Currently Working Shortcut

| Shortcut | Action |
| :---: | :--- |
| **`Alt + T`** | Toggle **Music / Media Mode** fullscreen overlay *(press `Esc` or click the red `✕` to close)* |

---

## 🗺️ Roadmap & Contributing

- [ ] Weekly stability & polish passes across popups, animations, and settings controls.
- [ ] Bring more standalone `apps/*.qml` utilities online with native Windows backends.
- [ ] Optional Windows sensor integration (GPU usage, CPU/GPU thermals, battery wattage/health).
- [ ] Gradually close the gap toward a **1:1 port** of `ii-p3drovfx`.

> 🐛 **Found a bug or want to help?** Open an Issue or PR with:
> 1. Your Windows version (e.g., Windows 11 25H2)
> 2. A screenshot (if visual)
> 3. The relevant snippet from `%LOCALAPPDATA%\quickshell\run\by-id\*\log.log`

---

## 🙏 Special Thanks

None of this would exist without the brilliant people behind:

| Project | Role |
| :--- | :--- |
| **[P3DROVFX/ii-p3drovfx](https://github.com/P3DROVFX/ii-p3drovfx)** | The original Material 3 Expressive Quickshell fork & visual inspiration |
| **[nunreasonable/ii-windows](https://github.com/nunreasonable/ii-windows)** | The Windows Quickshell runtime, native hooks & taskbar integration |
| **[end-4/dots-hyprland](https://github.com/end-4/dots-hyprland)** | The original illogical-impulse desktop shell |
| **[Quickshell](https://quickshell.outfoxxed.me/)** | The powerhouse engine making all of this possible |

…and a huge thank you to the creators of **matugen**, **wttr.in**, **LRCLib**, **BetterLyrics**, **lrcmux**, **NetEase**, **Google Material Symbols**, and every tiny open-source detail I might have forgotten to mention. You're all awesome! 💙

---

<div align="center">
<sub>Made with ☕, curiosity, and way too many Quickshell restarts.</sub>
</div>
