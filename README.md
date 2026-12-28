<div align="center">

<img src="docs/images/banner-en.png" alt="KWin Manager – smart snapping and automatic tiling for KDE Plasma 6" width="100%">

**English** · [Deutsch](README.de.md)

[![License: GPL-3.0-or-later](https://img.shields.io/badge/license-GPL--3.0--or--later-blue)](LICENSE)
![KDE Plasma 6](https://img.shields.io/badge/KDE%20Plasma-6-1d99f3?logo=kde&logoColor=white)
![Wayland & X11](https://img.shields.io/badge/Wayland%20%26%20X11-supported-2e9e5b)
![Version](https://img.shields.io/badge/version-2.6.0-informational)

</div>

KWin Manager is a KWin script that arranges windows on KDE Plasma 6. Drag a window to the
top of the screen and drop it onto a zone – or let every window find its place by itself.
`Ctrl`+`Alt`+`A` switches between the two modes. It runs inside KWin: no extra program,
no background service, nothing to compile.

<img src="docs/images/features-en.png" alt="The two modes and the seven features of KWin Manager" width="100%">

## Features

| | |
|---|---|
| **Snap Bar** | Drag a window to the top edge. A bar with your layouts slides down – drop the window onto a zone. |
| **Screen Edges** | Push a window against an edge or a corner for a half or a quarter. Hold it there and it grows up to the next window. |
| **Window Picker** | After a snap, the free room shows your other windows. Click one to fill the room. |
| **Tiling** | Every window gets its place: main and stack, columns, rows, grid, spiral, dwindle – or your own layouts. |
| **Window Magnet** | Windows stick to each other and to the screen. Touching windows resize together, fully in sync. |
| **Swap Windows** | Drop one window onto another and they trade places – by mouse or with `Ctrl`+`Alt`+`Shift`+arrow. |
| **Shortcuts** | Halves, quarters, thirds, center, maximize and every tiling action on the keyboard. |

Every feature can be switched on and off on its own. Each settings page has a live preview.

<img src="docs/images/screens/en-light/overview.png" alt="Settings editor – Overview" width="100%">

## Requirements

- KDE Plasma 6 (KWin 6), Wayland or X11
- Nothing else

## Installation

**From the KDE Store** – *System Settings* → *Window Management* → *KWin Scripts* →
**Get New…** → search for **KWin Manager** → **Install**. Tick it and click **Apply**.

**From a file** – download `kwinmanager-2.6.0.kwinscript` from the
[Releases](https://github.com/SeaQSoft/KWin-Manager/releases) page, then *KWin Scripts* →
**Install from File…**. Tick **KWin Manager** and click **Apply**.

**From the terminal**

```bash
kpackagetool6 --type KWin/Script --install kwinmanager-2.6.0.kwinscript   # first time
kpackagetool6 --type KWin/Script --upgrade kwinmanager-2.6.0.kwinscript   # update
```

Then tick **KWin Manager** in *KWin Scripts* and click **Apply**.

**After an update, log out and back in once.** KWin keeps a loaded script in memory.

**Coming from KSnapUnity?** KWin Manager is its successor with a new id. Install it like a
new script: on its first start it takes over your settings, layouts and keys and switches
KSnapUnity off. You can remove KSnapUnity afterwards.

### Optional: KWin Manager Glide

A small KWin effect that lets windows glide and resize smoothly when they snap, swap or
tile. Without it, tiling and swapping still glide; snapping jumps.

**From the KDE Store** – *System Settings* → *Desktop Effects* → **Get New…** → search for
**KWin Manager Glide** → **Install**. The button **Install Glide** in the settings editor
(*General* → *Motion*) opens its [store page](https://store.kde.org/p/2385323).

**From the terminal**

```bash
kpackagetool6 --type KWin/Effect --install kwinmanager-glide-2.6.0.tar.gz
```

Then open the settings editor → *General* → *Motion* and click **Enable Effect**.

## Getting started

1. Open the settings: *KWin Scripts* → gear icon next to *KWin Manager* →
   **Open settings editor** → **OK**.
2. Drag any window by its title bar to the top of the screen and drop it onto a zone.
3. Press `Ctrl`+`Alt`+`A` to switch to tiling – and again to switch back.

The [user guide](docs/user-guide.md) explains every page and setting.

## Shortcuts

| Keys | Action |
|---|---|
| `Ctrl`+`Alt`+`A` | Switch mode (snapping ⇄ tiling) |
| `Ctrl`+`Alt`+`←` `→` `↑` `↓` | Left, right, top, bottom half |
| `Ctrl`+`Alt`+`U` `I` `J` `K` | Top-left, top-right, bottom-left, bottom-right quarter |
| `Ctrl`+`Alt`+`D` `F` `G` | Left, center, right third |
| `Ctrl`+`Alt`+`E` `Y` | Left, right two thirds |
| `Ctrl`+`Alt`+`Return` | Maximize or restore |
| `Ctrl`+`Alt`+`C` | Center the window |
| `Ctrl`+`Alt`+`-` | Restore the size before snapping |
| `Ctrl`+`Alt`+`Shift`+arrow | Swap with the neighbouring window |
| `Ctrl`+`Alt`+`N` | Next tiling layout |
| `Ctrl`+`Alt`+`M` | Make it the main window |
| `Ctrl`+`Alt`+`O` | Float the window (leave tiling) |
| `Ctrl`+`Alt`+`.` `,` | Main area bigger, smaller |
| `Ctrl`+`Alt`+`]` `[` | One more, one less main window |

All keys can be changed on the *Shortcuts* page of the settings editor. Keys that another
program already uses are never taken without asking.

## Documentation

- [User guide](docs/user-guide.md) – every feature and setting, troubleshooting
- [Changelog](CHANGELOG.md)
- [Architecture](ARCHITECTURE.md) – how the code is built

## Translations

The interface follows the system language and is available in 62 languages. Each language
is a plain text file in [`i18n/`](i18n) with one line per text, in the order of
`i18n/master.txt`. Corrections are welcome:

```bash
python3 i18n/check.py     # line counts and placeholders
python3 i18n/build.py     # regenerates the language files of the package
```

## Building from source

```bash
git clone https://github.com/SeaQSoft/KWin-Manager.git
cd KWin-Manager
bash build.sh             # → dist/kwinmanager-<version>.kwinscript and the Glide package
bash install.sh           # install or update on this computer
bash tests/run.sh         # tests and code checks (needs PySide6)
```

## Reporting bugs

Open an [issue](https://github.com/SeaQSoft/KWin-Manager/issues) and add the log:

```bash
journalctl --user -b | grep "KWin Manager" | tail -n 30
```

## Support

If KWin Manager helps you, you can support its development:
[PayPal](https://paypal.me/SeaQSoft) · [Buy me a coffee](https://buymeacoffee.com/seaq)

## License

Copyright © 2026 SeaQ. KWin Manager is free software under the
[GNU General Public License v3.0 or later](LICENSE).
Not affiliated with KDE.
