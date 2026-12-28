# KWin Manager – User guide

**English** · [Deutsch](user-guide.de.md)

Version 2.6.0. This guide explains every feature and setting of KWin Manager.
For installation see the [README](../README.md#installation).

- [Opening the settings](#opening-the-settings)
- [Modes](#modes)
- [Snap Bar](#snap-bar)
- [Screen Edges](#screen-edges)
- [Window Picker](#window-picker)
- [Tiling](#tiling)
- [Window Magnet](#window-magnet)
- [Swap Windows](#swap-windows)
- [Shortcuts](#shortcuts)
- [Layouts](#layouts)
- [General](#general)
- [Troubleshooting](#troubleshooting)
- [Uninstalling](#uninstalling)

## Opening the settings

*System Settings* → *Window Management* → *KWin Scripts* → gear icon next to
*KWin Manager*. The quick settings open: switch the mode and each feature on or off there.
Tick **Open settings editor** and click **OK** to open the full settings editor.

The editor has a sidebar with every page and a **Search** field: type part of a setting's
name, or a key like `Ctrl+Alt+N`, and pick a result to jump to it.

On every feature page:

- the switch at the top turns the feature on or off;
- a changed setting gets a small reset button that brings back its default;
- **Restore Defaults** resets the whole page, and **Undo** brings your values back;
- **Advanced** opens the settings you rarely need.

Changes apply at once. There is no *Apply* button.

## Modes

<img src="images/screens/en-light/overview.png" alt="Overview page" width="100%">

Snapping by hand and automatic tiling would get in each other's way, so KWin Manager runs
them as two modes.

| Mode | Idea | Features |
|---|---|---|
| **Snapping** | You place windows. They snap into position. | Snap Bar, Screen Edges, Window Picker |
| **Tiling** | Windows arrange themselves. | Tiling |
| Both modes | | Window Magnet, Swap Windows, Shortcuts |

Switch with `Ctrl`+`Alt`+`A`, with the mode cards on the *Overview* page or with the switch
at the bottom of the sidebar. A feature of the other mode shows **Paused** in the sidebar.

Both modes exist only when *Tiling* and at least one snapping feature are on. Otherwise only
the mode that is on runs, and the mode key does nothing.

## Snap Bar

<img src="images/screens/en-light/snapbar.png" alt="Snap Bar page" width="100%">

Drag a window by its title bar to the top edge. A bar with your layouts slides down. Drop
the window onto a zone and it fills exactly that area, with the gaps set on *General*.
Drag it away again and it gets its old size back. **Test on Screen** shows the bar without
dragging.

| Setting | What it does |
|---|---|
| Style | System, light or dark colors |
| Use system accent color | Zone color from Plasma; turn it off to pick an accent color |
| Size | Size of the bar |
| Show names | Layout and zone names in the bar |
| Layouts | Which layouts the bar shows, in which order – see [Layouts](#layouts) |
| Show where the window lands | Preview of the zone under the cursor |
| Small handle first | A small handle appears first; the bar opens when you get closer |
| Handle distance | Where the handle appears |

**Advanced:** shape (layout width, layouts per row, corner radius, opacity), opening
(distance from top, active width of the top edge, delay), closing (distance, delay) and
animation (motion curve, fade, slide distance, open and close duration).

## Screen Edges

<img src="images/screens/en-light/edges.png" alt="Screen Edges page" width="100%">

Push a window against an edge or a corner: top for maximize, left and right for halves,
bottom for the bottom half, corners for quarters.

| Setting | What it does |
|---|---|
| Fit around windows | If a window sits at the bottom, the top edge gives the top half instead of maximizing. Halves and quarters leave snapped windows uncovered. |
| Hold to expand | Keep the window at the edge a moment longer and it grows up to the next window. The preview shows it. |
| Hold time | How long to hold |
| Show where the window lands | Preview of the target area |
| Pause KDE screen edges | Pauses Plasma's own edge tiling while KWin Manager runs, to avoid double reactions. Your KDE settings stay unchanged. |

**Advanced:** edge distance, edge delay and corner size.

## Window Picker

<img src="images/screens/en-light/picker.png" alt="Window Picker page" width="100%">

After a snap, the free room shows your other windows of the same screen and desktop.

- **Click** a window: it fills the free room.
- **Drag** it to the upper or lower part (left or right in a wide room): it fills that half,
  down to an eighth of the screen.
- One window left fills the rest by itself; with more, the picker shows up again.
- Arrow keys choose, `Enter` places, `Esc` closes. The **X** on a card closes that window
  the normal way. A click on a free spot closes the picker.

| Setting | What it does |
|---|---|
| Show after keyboard snapping | Also when a window is snapped with a shortcut |
| Show after maximizing | The picker takes one half. A window chosen there puts the maximized one into the other half. |
| Side | Which half the picker takes after maximizing: right, left or bottom |

## Tiling

<img src="images/screens/en-light/tiling.png" alt="Tiling page" width="100%">

Every window gets its place automatically. New windows join, closed or minimized ones make
room. Dialogs always float.

| Setting | What it does |
|---|---|
| Layout | Main and stack, main in the middle, columns, rows, grid, spiral, dwindle, one at a time |
| Your Layouts | Layouts from the layout editor. Window 1 gets zone 1 and so on; more windows share the last zone. |
| Main size | Width of the main area; also changes when you resize the main window by hand |
| Main windows | Number of main windows (for *Main and stack*) |
| Main side | Main area left or right |
| New windows | Join at the end, take the main place, or open next to the active window |
| Always floating | Applications that are never arranged. **Add an open application** picks one. |

Pull a window out of the tiling by hand and KWin Manager asks: only this time, or always
for this application. Maximizing a tiled window pauses tiling for it; restored, it returns
to its place.

**Advanced:**

- **Layout by number of windows** – switch the layout by itself, e.g. two windows side by
  side, from three main and stack, from five a grid.
- **Single Window** – a width below 100 % keeps a lone window centered (nice on wide
  screens); *No outer margin* lets it use the whole screen.
- **Use KWin's own tiles (experimental)** – off by default.

## Window Magnet

<img src="images/screens/en-light/magnet.png" alt="Window Magnet page" width="100%">

Windows stick to each other and to the screen edges, also on fast moves.

| Setting | What it does |
|---|---|
| Other windows | Stick to other windows |
| Keep window gap | Keep the gap from *General* between them |
| Screen edges | Stick to the screen edges |
| Corners | Off: a window sticks to one screen edge at a time and is never pulled into a corner |
| Also while resizing | Edges stick while you resize, too |
| Snap distance | How close an edge must be to stick |
| Overlap resistance | Stops a window before it covers another |

**Linked Resizing** works even when the magnet is off:

| Setting | What it does |
|---|---|
| Resize touching windows together | Windows that touch the one you resize move their shared edge along – nothing overlaps, no gap opens |
| Fully in sync | KWin moves the touching windows itself, in the same frame. Works for snapped windows when the outer margin is half the gap; otherwise the neighbours follow as before. |
| Keep edges aligned | Windows above each other keep their left and right edges together, windows side by side their top and bottom edges |
| Shake to release | Shake the mouse to resize only one window |
| Fade other windows | Windows that do not follow are shown transparent while you resize |
| Pause KDE window snapping | Pauses Plasma's own snap zones while the magnet is on. Your KDE settings stay unchanged. |

## Swap Windows

<img src="images/screens/en-light/swap.png" alt="Swap Windows page" width="100%">

Drop one window onto another and they trade places – the same in both modes. Or press
`Ctrl`+`Alt`+`Shift`+arrow to swap with the neighbour in that direction.

| Setting | What it does |
|---|---|
| Drag to swap | Swap by dropping a window onto another one |
| Highlight the other window | Preview of the swap target while you drag |
| Animation | Shared with all features – see [General](#general) |
| Custom overlap | Snapping mode only: own value for how much of the other window must be covered |
| Required overlap | That value |
| Hold to lay it over | Snapping mode: keep a window over another one for a moment and it is laid on top instead of swapping |
| Hold time | How long to hold; let go quicker and the windows swap |

## Shortcuts

<img src="images/screens/en-light/shortcuts.png" alt="Shortcuts page" width="100%">

All actions are normal KDE global shortcuts, grouped in tabs: *Snap*, *Windows*, *Tiling* and
*Features*. Click a key to change it.

- **Key scheme** sets the keys of all actions at once: `Ctrl`+`Alt` (default),
  `Meta`+`Ctrl`+`Alt`, `Meta`+`Shift` or `Ctrl`+`Alt` with the number block.
- **Reset all keys** gives every action the key of the chosen scheme again.
- **Keys already in use:** a key another program uses is not taken. The list shows the
  conflicts; **Take it over** takes a single key, **Take over all** all of them, **Keep them**
  leaves everything as it is.

The default keys are listed in the [README](../README.md#shortcuts). Actions without a
default key (feature switches, move the window one place on or back) can get one here.

## Layouts

<img src="images/screens/en-light/layouts.png" alt="Layouts page" width="100%">

The layouts of the snap bar, also usable for tiling.

- Drag the cards to change their order. **In bar** shows or hides a layout in the snap bar.
- **New layout**, or a double-click on a card, opens the layout editor: click a zone to
  select it, double-click to split it, drag the dividers. *Snap dividers* keeps them at
  ¼, ⅓, ½ and so on; *Load template…* starts from an existing layout.
- A card can also be edited, duplicated or deleted.
- **Restore default layouts** brings back the six original layouts.

## General

<img src="images/screens/en-light/general.png" alt="General page" width="100%">

Settings that all features share.

| Setting | What it does |
|---|---|
| Between windows | Gap between snapped and tiled windows |
| To screen edge | Margin to the screen edge |
| Restore size when dragged away | A snapped window gets its old size back when you drag it away |
| Previews in accent color | Off: neutral preview frame |
| Animate windows | Windows glide and resize smoothly when they snap, swap or tile |
| Duration | Length of the animation |
| Curve | How windows move: smooth, quick, bouncy, dynamic (fast start, long finish), soft or linear |

**Advanced – Apps left out:** window classes KWin Manager Glide never animates, separated by
commas. By default `krunner,yakuake`.

**KWin Manager Glide** is a separate effect package (see the
[README](../README.md#optional-kwin-manager-glide)). This page shows whether it is installed
and switched on. While it is missing, **Install Glide** opens its page in the KDE Store.
**Enable Effect** switches it on. If Plasma's own maximize effect jumps,
**Let Glide animate maximizing** hands maximizing over to Glide. Nothing changes until you
click one of these buttons.

## Troubleshooting

**The snap bar does not appear.**
Check that KWin Manager is ticked in *KWin Scripts*, that you are in snapping mode and that
*Snap Bar* is on. Drag a normal, resizable window by its title bar.

**The mode key does nothing.**
Both modes need *Tiling* and at least one snapping feature switched on.

**Tiling moves a window I want to keep where it is.**
Press `Ctrl`+`Alt`+`O`, or add the application under *Tiling* → *Always floating*.

**Two things happen when I drag a window to an edge.**
Plasma's own edge tiling or snap zones react, too. Keep *Pause KDE screen edges* and
*Pause KDE window snapping* switched on – both are on by default.

**A shortcut does not work.**
Another program may use the key. Open *Shortcuts* and look at *Keys already in use*.

**Windows do not glide when they snap.**
Install KWin Manager Glide and switch it on under *General* → *Motion*.

**I updated, but the old version is still running.**
Log out and back in once. The version is shown on the *About* page.

**How do I report a bug?**
Open an issue and add the log:

```bash
journalctl --user -b | grep "KWin Manager" | tail -n 30
```

For more detail, add `debugLog=true` under `[%General]` in `~/.config/kwinmanager.ini`
with a text editor, log out and in again, and repeat what went wrong.

## Uninstalling

```bash
kpackagetool6 --type KWin/Script --remove kwinmanager
kpackagetool6 --type KWin/Effect --remove kwinmanager_glide   # if installed
rm ~/.config/kwinmanager.ini                                # optional: your settings and layouts
```

Or untick and remove the script in *KWin Scripts*. Log out and back in afterwards.
