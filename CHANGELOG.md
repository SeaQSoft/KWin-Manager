# Changelog

All notable changes to KWin Manager (formerly KSnapUnity). Dates are release dates.

## 2.6.0 – 2026-12-28

**New**
- **Snap bar with a new look:** zones with a fine outline, round only at the outer corners of a layout, the zone under the cursor in plain accent color, a soft shadow. The layouts are a little bigger and the bar sits a bit further from the top edge
- **New icon**, and a bigger header with more room in the sidebar of the settings editor
- **Install Glide:** while KWin Manager Glide is missing, a button on the *General* page opens its page in the KDE Store

**Changed**
- New defaults for the snap bar: layout width 96 px (was 72), slide distance 24 px (was 12). Values you set yourself stay

**Fixes**
- The shadow of the snap bar no longer shows a hard line at its lower edge
- The X on the cards of the Window Picker sits exactly in the middle of its circle, with every font
- The *General* page notices at once when Glide gets installed or switched on while it is open
- The links in the README lead to the right GitHub repository

**Inside**
- KWin Manager Glide is unchanged, only its version number follows
- 615 automatic tests; the new text in 62 languages

## 2.5.0 – 2026-12-25 – KWin Manager

**Update note:** KSnapUnity is now **KWin Manager** with the new script id `kwinmanager`. Install it like a new script: on its first start it takes over your settings, layouts and keys from KSnapUnity and switches the old script off. Log out and back in once.

**New**
- **Window Picker:** after a snap, the free room shows your other windows – click one to fill the room, or drag it into a part of it. Optional after keyboard snapping and after maximizing (with a fixed side)
- **Fully in sync resizing:** snapped windows that touch move their shared edge in the same frame while you drag
- **Hold to lay it over:** in snapping mode, hold a window over another one for a moment to lay it on top instead of swapping
- **KWin Manager Glide:** an optional KWin effect that lets windows glide and resize smoothly when they snap, swap, tile or maximize. Switched on only with your consent, from the *General* page
- **Motion curve:** choose how windows move – smooth, quick, bouncy, dynamic, soft or linear (*General* → *Motion*), for Glide and for the script's own tiling and swap animation
- Glide keeps the blur behind see-through windows while they move, animates dialogs too, leaves windows on other desktops alone and skips apps you list (*Apps left out*, by default KRunner and Yakuake)
- `Esc` cancels a drag or a resize: the window and its neighbours go back to where they were

**Settings editor – rebuilt**
- New layout with a sidebar, an *Overview* page with mode cards and every feature at a glance
- Search across all settings and shortcuts, also by keys
- Every page has the feature switch at the top; features of the other mode show *Paused*
- Reset button on each changed setting, *Restore Defaults* per page with *Undo*
- Rarely needed settings sit under *Advanced*
- Typing works in the search field and in the layout name
- Modes are called *Snapping* and *Tiling*

**Fixes**
- A window snapped while maximized no longer keeps the maximized size as its old size
- Maximizing right after snapping is no longer undone; maximizing a tiled window pauses tiling for it and it returns to its tile afterwards
- The minimum size of an application is respected when it snaps
- Windows that are fully covered no longer count when free room is measured
- Separate virtual desktops per screen are respected
- *Fit around windows* follows the window to another screen
- Releasing a window while the snap bar slides in hits the zone that is drawn
- A key that another program uses is never taken silently; changing the key scheme no longer reports our own keys as conflicts
- *Restore default layouts* keeps the layouts' ids, deleted layouts leave the tiling rules
- Neighbours that resize together no longer let go on slow mouse turns

**Inside**
- Tests against KWin 6.8; 611 automatic tests plus rule, layer and reference checks
- All new texts in 62 languages

## 2.4.4 – one way to swap, rebuilt inside
**Update note:** the script id is now `ksnapunity` (was `kdesnaplayout`). Install 2.4.4 like a new script – on its first start it takes over your settings, layouts and keys and switches the old script off. Log out and back in once.

**Swap windows – the same in both modes**
- One key for swapping in both modes: `Ctrl`+`Alt`+`Shift`+arrow. In mode 2 the snap keys (`Ctrl`+`Alt`+arrow) no longer swap
- New option **Animate swapping** (on by default): both windows glide to their new places – by drag and by key, tiled, floating or mixed, also out of KDE's own tiles
- **Show swap preview** is on by default and lights up only when a swap is really possible
- **Own sensitivity in mode 1** (on by default) with an *Overlap* slider: how much of the other window has to be covered
- A window grabbed while it still glides stays with the cursor; no more gap after swapping

**Automatic tiling**
- Pull a window out of the tiling by hand and KSnapUnity asks: *Only this time* or *Always for this app*
- **Use KWin's own tiles** is marked experimental and switched off once for everyone; tiles it left behind are cleared when you leave mode 2 (windows no longer jump back into them)
- Own layouts show up in the layout lists at once
- Automatic tiling is on by default

**Snap bar and screen edges**
- With the one-stage bar, zones count only once the bar has slid in; a zone under a resting cursor lights up by itself
- The preview never glides across the screen when the cursor moves to another monitor
- One preview for everything: bar zone before screen edge before swap target

**Fixes**
- A window grabbed right after `Meta`+arrow (or a snap key) is no longer pulled back
- *Always floating → Add an open application* opens again
- Arranging can no longer get stuck after an error (minimize/full screen kept working)
- KDE's own edge tiling follows the switches at once
- Taking over old shortcuts: if the new action refuses a key, the old one keeps it and it is tried again on the next start

**Inside**
- Rebuilt into small typed parts with a drag state machine, no part depends on another in a ring; views get only what they show (see `ARCHITECTURE.md`)
- 375 automatic tests plus rule, layer and reference checks
- Real errors always go to the journal; details with `debugLog=true`
- Package one third smaller (981 → 657 KB): the English texts are stored once instead of in every language file
- All texts in 62 languages

## 2.4.2 – lighter
- Only the language in use is loaded at start (one small file in `contents/lang/` instead of all 62 languages at once) – less memory
- The see-through overlay only opens while dragging when it has something to show (snap bar, edge or swap preview); in tiling mode it stays closed
- While dragging, the list of windows is collected once instead of on every mouse step

## 2.4.1 – smoother magnet
- **Fast moves pass:** dragged quickly, a window glides past edges and windows; it only snaps when you slow down near them
- **No flicker at the border:** a snapped edge lets go a few pixels further out than it snapped in
- **No more pull into corners:** a window sticks to one screen edge at a time; new option *Snap into screen corners* (off by default)
- **Lining up only with neighbours:** edges line up with a window right above/below or beside – no more jumping onto windows further away
- Touching windows follow a resized one at most once per frame, always with the newest size (smoother on fast mice); tiled windows the same
- Dropdown lists in the editor open right below the box, as wide as the box

## 2.4.0 – rebuilt inside
- The script is split into small parts (`ui/core`, `ui/view`, `ui/settings`, `code/`); `main.qml` went from 2184 to 244 lines, the settings page from 2698 to 274 – same look, same behavior
- Central logging (`journalctl --user -f | grep kdesnaplayout`, more with `debugLog=true`)
- Quick settings: a mode key with a backslash or a quote no longer breaks writing them
- Tests are part of the repository (`bash tests/run.sh`), plus rule and reference checks in `tools/`

## 2.3.6
- **Swap windows fixed:** a dragged window could pick itself as the swap target – the blue box showed its own start position and on drop it jumped back or became full screen. Windows are now compared by id
- Swapping only arms after the cursor moved a bit and rested over the other window for a moment; passing over a window no longer swaps
- On drop the target is checked again; hidden windows, windows of other activities, maximized windows and windows on another screen are never a target
- The switch "Drop a window onto another one" now also applies in tiling mode
- New option **Show swap preview** (off by default); the arrow symbol is gone

## 2.3.5
- **Tool tips are no windows:** resting the mouse on a title bar button (e.g. "Close") no longer opens an empty tile that pushes the windows aside – tool tips, menus and pop-ups are left alone by tiling, magnet and snapping
- **Live resize in tiling mode:** while you drag the edge of a tiled window, the other windows follow at once instead of after letting go
- **Softer window magnet:** snaps from 10 px (was 16), holds with 24 px (was 48) and lets go after 0.12 s of pushing (was 0.6 s) – windows no longer stick to screen edges or jump into corners. Old default values are changed once, own values stay

## 2.3.4 – KSnapUnity
- Renamed to **KSnapUnity** – *Snap Smarter. Work Better.* The script id stays `kdesnaplayout`, so updates keep your settings, layouts and keys
- **Two modes:** mode 1 = snap bar and screen edges, mode 2 = automatic tiling. **Ctrl+Alt+A** switches (moved once from Ctrl+Alt+Space; a key you chose yourself stays)
- **Automatic tiling, much extended** (best of Krohnkite and Polonium): dwindle layout, own layouts from the layout builder, layout by number of windows, main area left or right, where new windows join, centered single window, always-floating applications, more/fewer main windows by key
- **Smooth animation:** windows glide to their place – the size changes once, only the position glides; new and restored windows appear directly in place
- No more gaps after closing a window (closing windows no longer keep their tile)
- **Swap windows** by dropping one window onto another, in both modes; the swap button on borders was removed
- **Live previews** on the pages Screen edges, Window magnet, Automatic tiling and Swap windows – animated, with your own settings
- **Quick settings** redesigned: switches, mode switch, the real mode key; changes sync both ways with the settings editor
- Settings editor: resizable on all edges, stacks like a normal window, compact mode badge, no scroll bar in the sidebar, lists never cut off, U.N.I.T.Y. on the About page, support buttons
- Removed: window switcher, excluded applications, Meta+Alt+S
- All new texts in 62 languages

## 2.0.0 – SnapMagic for KWin
- Renamed to **SnapMagic for KWin** with a new logo – the script id stays `kdesnaplayout`, so updates keep your settings, layouts and keys
- **Window magnet holds on fast moves:** an edge that runs into another window stays there, also when the mouse jumps far past it in one step. It lets go only when you shake the mouse, keep pushing for a moment or pull back
- **Sticky edges chain through all windows:** every window that touches a moving edge – directly or through other windows – follows, in all directions. A big window next to two small ones no longer leaves one behind
- **Automatic tiling** (like Krohnkite): main and stack, main in the middle, columns, rows, grid, spiral, one at a time; size of the main area, number of main windows, new windows first; float a window to take it out
- **Swap windows:** drop a window onto another one, click the *Swap* button on their shared border, or press Ctrl+Alt+Shift+arrow
- **Window switcher:** all windows as live previews, pick one with the arrow keys, by typing or with the mouse (Ctrl+Alt+Tab)
- 12 new shortcuts for swapping, tiling and the switcher; **Meta+Alt+S** opens the settings directly
- The dialog behind the gear icon now only opens the settings; the settings editor is now simply called **Settings**
- New texts in all 62 languages

## 1.9.0
- **Hold to fill:** a short push at an edge gives the half or quarter; held a moment longer, the window grows up to the next window (all edges and corners, adjustable hold time). The windows then touch, so sticky edges keep them together
- **KDE's own edge tiling and its outline are paused** while SeaQ Snap Layout runs, so only one preview appears; KDE's snap zones pause while the magnet is on. Nothing is written to `kwinrc` – switched off, disabled or removed, KDE's behavior is back
- Previews: separate switches for the snap bar and the screen edges, clearly labeled; off means no preview at all
- Buttons, switches and sliders in the system accent color, the same with every Plasma style
- About & Help: *Donate with PayPal* and *Buy me a coffee* buttons
- New texts in all 62 languages

## 1.8.0
- Renamed to **SeaQ Snap Layout (for KDE)** – the script id stays `kdesnaplayout`, so updates keep your settings and keys
- **Sticky edges:** resize a window and the windows touching it follow – shared edges move together, the gap is kept, nothing overlaps
- Stacked windows keep their edges in line; shake the mouse while resizing to let the others go; windows that do not follow are faded
- Only windows that really face each other are linked, edges on the screen border never; minimum sizes and the free screen area are respected
- Window magnet uses the geometry KWin reports with each step (more reliable on Wayland); while resizing, the dragged window stays with KWin and the magnet applies on release
- New texts in all 62 languages

## 1.7.1
- Window magnet: windows no longer slide over each other – a window stops at the edge of another one and only lets go after a firm push (new setting *Resistance against overlapping*, default 48 px). Also works at the screen edges
- Quick menu: once clicked, the *Open Snap Layout settings editor* button is filled with the system accent color (text in the matching selection color – white on dark, black on light accents)
- Settings editor opens larger; the sidebar is wider, section headers wrap, the page list scrolls on its own and the feature switches no longer overlap
- New monitor illustrations for screen edges and window magnet
- Keyboard page: the key editor wraps inside its panel; new *Reset to default* per action (also as a small arrow next to changed keys) and *Reset all* for every key
- Author: SeaQ
- New texts in all 62 languages

## 1.7.0
- **Screen edges:** push a window against an edge or corner – top maximizes (or fullscreen / top half / off), left and right give halves, bottom gives the bottom half, corners give quarters
- **Smart fill:** if a window is already snapped at the bottom, the top edge fills only the space above it; halves and quarters never cover snapped windows
- Push delay, edge distance and corner size are adjustable
- **Window magnet:** windows stick to each other and to the screen edges while moving and resizing; adjustable snap distance, optional gap between windows
- **Keyboard shortcuts:** 20 actions (halves, quarters, thirds, two thirds, maximize, center, restore, feature switches) with six ready-made key schemes – default Ctrl+Alt + key
- Change single keys in the editor: usual combinations with one click or your own combination; keys already in use are shown and can be taken over
- Snap bar, screen edges, magnet and shortcuts can each be switched on and off on their own – also from the sidebar
- Previews in the accent color or as a neutral frame
- Hints when Plasma's own edge actions or snap zones would react to the same drag
- New sidebar sections “Snap bar” and “More ways to snap”, new pages Screen edges, Window magnet, Keyboard shortcuts
- All new texts in 62 languages
- Manual: new chapters for the three new features and a full key reference

## 1.6.5
- The settings editor takes **all** its colors from the system color scheme – text included. Controls no longer pick up the Plasma style colors, which could be light-on-light with a light color scheme
- Percent label in the layout designer uses the system's text-on-accent color

## 1.6.4
- The editor's title bar copies the measurements of your window decoration: height, button size and spacing, title font and alignment
- Aurorae themes: reads the theme's own layout values and the "Button size" setting; Breeze-like decorations: sizes follow the title font
- The window icon only appears when your decoration has a menu button, just like on real windows
- Decoration, button size and font changes are picked up live while the editor is open

## 1.6.3
- The window decoration is read the same way KWin reads it (`kwinrc` → `kdedefaults/kwinrc` → `/etc/xdg/kwinrc`), so decorations set by a Global Theme are recognised on every system
- Aurorae buttons are searched in the home folder, `/usr/local/share` and `/usr/share`
- Fixed "Cannot read property 'dragWin' of null" messages after the script is reloaded

## 1.6.0 – 1.6.2
- Renamed to **KDE Snap Layout**
- Settings editor with sidebar: General, Appearance, Behavior & Animation, Layouts, About & Help
- Minimal quick menu behind the gear icon: open the editor, snap bar colors
- Interface in 62 languages, following the system language (right-to-left included)
- Custom accent color with a color wheel
- Editor buttons drawn like the system decoration, Aurorae themes supported

## Earlier versions
- Developed as "Win11 Snap-Layouts": snap bar at the top edge, two-stage handle, landing preview, drag & drop layout order, layout designer, animation settings
