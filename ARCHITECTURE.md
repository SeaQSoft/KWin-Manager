# KWin Manager – how the code is laid out

A KWin 6 declarative script (QML + JavaScript). Author: SeaQ.

## Start

- `ui/main.qml` – loads one language (`contents/lang/<lang>.qml`), then `App.qml`.
- `ui/App.qml` – the root (`objectName: "kwinmanager"`). Creates every part below and
  only creates the parts, wires them together and starts them up.

## Rules

- Pure logic lives in `code/*.js` (no KWin, no QML) and is tested directly in `tests/test_logic.py`.
- KWin's `Workspace` is asked only in `core/KWinAdapter.qml`; its signals are followed in
  `core/WindowHooks.qml`. Windows and screens are compared by id/name (`sameWin`, `sameOutput`):
  KWin can hand out different objects for the same thing.
- kwinrc is read only in `core/KwinConfig.qml`. It is never written by hand – only through
  Plasma's scripting interface (`code/quick.js`, `core/Migration.qml`).
- Default values live only in `code/defaults.js`; fixed numbers, the name and the titles of our
  own windows in `code/constants.js`; the names the script had before in `code/oldnames.js`.
- Parts talk through functions (`drag.hold(...)`, `magnet.beginDrag(...)`), not by
  setting each other's properties.
- Every part cleans up after itself in `Component.onDestruction`.
- Objects that bindings read (`shortcuts.keys`, the settings maps) are replaced as a whole,
  never changed in place, so every binding follows them (no `x.revision;` tricks).
- A flag that blocks work (`Tiler.applying`) is reset in `finally`, never only at the end.
- `tools/check_rules.py --strict` (run by `tests/run.sh`): files ≤ 300/250 lines, functions
  ≤ 40 lines, lines ≤ 100 chars, no `var` in QML, no direct `Workspace` use outside the adapter,
  no unused imports (also Qt/KDE modules and folders none of whose types is used).

## Layers

| Layer | Parts | May use |
|---|---|---|
| 0 base | SettingsStore, KwinConfig, KWinAdapter, ScreenState, SnapMemory, Modes, DragContext, WindowHolder, ColorScheme, DecorationReader, KdeOptions, LayoutStore, ShortcutService, PreviewState, Snapper | layer 0 only |
| 1 features | Magnet, Edge, SnapBar, Swap controllers; Tiler and its Tile* parts, KwinTiles | layers 0–1 |
| 2 control | DragMachine, WindowHooks, CommandRouter, EditorWindow, QuickSettingsSync, Migration, KeyMigration | layers 0–2 |
| 3 root | App.qml – only puts the parts together | everything |

- A part names what it needs, with its type: `required property KWinAdapter adapter`,
  `required property SettingsStore settings` … – no all-purpose `app`, no untyped `var`.
- Nobody sets another part's properties; it calls a function of that part or reacts to its signal.
- No rings: if A needs B, B never needs A (also not over C). Parts that would need each other
  share a small base part instead (`PreviewState`, `Snapper`), or the control layer decides
  for them (DragMachine tells swapping when a bar zone or an edge has the cursor).
- No part needs a view. Controllers only hold state; the overlay draws and animates it.
- `tools/check_layers.py --strict` (in `tests/run.sh`) checks all of this for every part. No
  part uses `app` any more; `App.qml` creates the parts, wires them together and starts them up.
- The settings pages read and write `vm.settings` (the SettingsStore) directly: it is the
  model, and every value is a plain setting. A second layer of 100+ properties would only
  repeat it. Everything that is not a plain setting (reset, app list, layouts, keys) goes
  through a function of `EditorModel` or of a part.
- Views never see `app` either: the editor views get `vm` (`ui/EditorModel.qml`, a view model
  over the parts), `OverlayWindow`, `Osd` and `FloatAsk` get the typed parts they show.
  `check_layers.py` checks the views too.

## Parts (`ui/core/`)

| Part | Job |
|---|---|
| SettingsStore | `~/.config/kwinmanager.ini` (names and types; defaults from defaults.js) |
| KwinConfig | reads kwinrc (user → kdedefaults → /etc/xdg) |
| QuickSettingsSync | quick menu in kwinrc ↔ settings; one-time value updates (`migrateTune`) |
| Migration | after a rename: settings of the old script taken over once, old script off |
| KeyMigration | after a rename: all keys of the old actions moved once, a stranger's key never taken |
| KWinAdapter | window registry: cursor, windows, screens, eligibility, areas, tiles |
| ScreenState | the screen in use and its areas (`curOutput`, `scrGeo`, `areaGeo`, `virtGeo`); `screenChanging()` before it switches |
| Modes | which features run right now (mode 1 / mode 2, `snapOn`, `edgeOn`, `tilingMode`) |
| DragContext | what is known about the drag right now (written by DragMachine, read by the features) |
| SnapMemory | windows the script snapped and their size before (`get`, `set`, `remove`, `clear`) |
| Snapper | puts a window into a place and remembers its free size (bar, edges, keys) |
| PreviewState | the one preview box: bar zone > screen edge > swap target (`want`, `drop`); desktop coordinates, the overlay places it |
| WindowHooks | connects to every window's move/resize signals |
| DragMachine | turns KWin's move/resize signals into events for `code/dragstate.js` (the state machine: idle, moving, resizing, placing) and carries out its actions |
| WindowHolder | keeps placed windows where they belong for a moment (`hold`, `place`) |
| SnapBarController | the snap bar's state and the zone under the cursor (sizes from `code/barmetrics.js`, the same numbers the view uses) |
| EdgeController | screen edges and corners (always on: halves, quarters, top = maximize) |
| MagnetController | window magnet and sticky edges while resizing |
| SwapController / SwapByKey | swapping windows by drag and by key (same rules in both modes) |
| CommandRouter | shortcuts → actions |
| TileLayouts / TileActions / TileResize / TileAnimator / TileWatch | automatic tiling (with `../Tiler.qml`); the Tile* parts change the tiler only through its functions (`setOrder`, `beginApply` …) |
| KwinTiles | automatic tiling through KWin's own tiles (experimental) |
| LayoutStore | the snap layouts (own layouts have a fixed `uid`) |
| EditorWindow / DecorationReader / KdeOptions / ColorScheme | editor window, title bar look, KDE's own edge options, colors |

Views: `ui/view/OverlayWindow.qml` (preview + snap bar, one screen at a time; opens, closes
and animates itself from the bar's state; gets `bar`, `preview`, `screen`, `settings`, `modes`,
`colors`), `ui/view/EditorDialog.qml` (the settings editor,
built on first opening; gets `vm: EditorModel`), `ui/Osd.qml`, `ui/FloatAsk.qml` (`colors`).
Settings pages: `ui/settings/`.

## Logging

Only through `code/debug.js` (no `console.*`, checked):
- `D.error(area, msg, err)` – something went wrong; always in the journal.
- `D.info(area, msg)` – a decision worth tracing; only with `debugLog=true` in `kwinmanager.ini`.
- `D.quiet(area, why, err)` – an error that is expected now and then, and `why` says when
  (a window that is just closing, an older KWin without a property); only with
  `debugLog=true`. Anything else that fails – settings not saved, kwinrc not read, our own
  editor window – is a real error and goes to `D.error`.

Every line is written as a warning: KWin lets only warnings of scripts through to the journal.
Details are switched on with `debugLog=true` in `~/.config/kwinmanager.ini` (section `[%General]`,
edit it while logged out); then a line at start names the version.

Read with `journalctl --user -b --no-pager | grep 'KWin Manager'`.

## Tests

`bash tests/run.sh` (PySide6, offscreen; about 2–3 minutes) runs:

| File | What it covers |
|---|---|
| `test_logic.py` | the layout maths, the drag state machine (every state × event), defaults vs. `main.xml` |
| `test_units.py` | geometry, edges, keys, layouts, shake, swap helpers |
| `test_lang.py` | the language is loaded before the app starts |
| `test_features.py`, `test_snap.py`, `test_new.py` | the features through the QML parts |
| `test_kwintiles.py` | automatic tiling through KWin's own tiles |
| `test_editor.py` | the settings editor (opened lazily, dropdowns, colors) |
| `test_migrate.py` | moving over from the old names (`ksnapunity`, `kdesnaplayout`): settings, all keys, old script off, note shown once |
| `test_known.py` | the problems of the 2.4.5 analysis: open ones are listed, fixed ones are guarded |
| `test_install.py` | `install.sh` in a throw-away home: the old script goes only once everything is taken over |
| `test_sim.py` | awkward KWin sequences the script has to survive |
| `test_behaviour.py` | today's behaviour frozen with lagging steps like a real KWin |

The KWin stand-in lives in `tests/mock` (fake windows, tiles, screens, kglobalaccel);
`tests/kwinsim.py` plays event sequences on it: lagging steps, doubled steps, a window
closed during a drag, a second screen, a second object for the same window, a KWin that
puts a window back into its tile.

After the tests: `tools/check_rules.py --strict` (file/function/line size, no `var` in QML,
no `Workspace` outside the adapter, no `console.*`, a header comment in every file),
`tools/check_refs.py` (every `vm.` reference exists on EditorModel), `tools/check_layers.py --strict`.
Pictures for the docs: `bash tools/screenshots.sh` renders the real editor offscreen (with the
mock and the icon stand-in in `tools/shotkit/`) to `docs/images/screens/<lang>-<light|dark>/`;
`python3 tools/graphics.py` then draws the banners, the feature overview and the KDE Store
pictures (`docs/images/store/`, not kept in git) from them.

Translations: `i18n/` (`master.txt` line N ↔ `<lang>.txt` line N), built by `i18n/build.py`
into `contents/lang/<lang>.qml` (only the texts, by line number; `null` = as English) and
`code/sources.js` (the English texts, once). Only the language in use is loaded.
(run by `build.sh`); `i18n/check.py` checks every language file.
