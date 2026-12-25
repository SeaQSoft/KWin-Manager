import QtQuick
import ".."
import "../../code/debug.js" as D
import "../../code/swap.js" as S

// Swapping by key: the active window trades places with the window you see
// next to it in a direction. `swap` is SwapController.qml.
QtObject {
    id: byKey
    required property SwapController swap
    required property KWinAdapter adapter
    required property Modes modes
    required property Tiler tiling
    // The window you see next to w in a direction ("left", "right", "up",
    // "down"): looked up from w's edge outwards, topmost window first, so a
    // window hidden behind another one is never taken.
    function neighbourIn(w, dir) {
        const seen = visibleNeighbour(w, dir);
        if (seen) return seen;
        return nearestIn(w, dir);
    }
    function visibleNeighbour(w, dir) {
        const r = adapter.rectOf(w.frameGeometry), a = adapter.areaOf(w);
        const dx = dir === "left" ? -1 : dir === "right" ? 1 : 0;
        const dy = dir === "up" ? -1 : dir === "down" ? 1 : 0;
        // start lines: the middle of the shared side, then a quarter either way
        const across = [0.5, 0.25, 0.75];
        for (let k = 0; k < across.length; k++) {
            let x = dx > 0 ? r.x + r.width : dx < 0 ? r.x - 1 : r.x + r.width * across[k];
            let y = dy > 0 ? r.y + r.height : dy < 0 ? r.y - 1 : r.y + r.height * across[k];
            for (let step = 0; step < 4000; step += 16) {
                const p = { x: x + dx * step, y: y + dy * step };
                if (p.x < a.x || p.y < a.y || p.x >= a.x + a.width || p.y >= a.y + a.height)
                    break;
                const o = adapter.windowAt(p, w);
                if (o && adapter.isEligible(o) && !adapter.sameWin(o, w) &&
                        !(o.output && w.output && !adapter.sameOutput(o.output, w.output))) {
                    D.info("swap", "key: " + dir + " -> " + o.resourceClass);
                    return o;
                }
            }
        }
        return null;
    }
    // fallback: the nearest visible window in that direction
    function nearestIn(w, dir) {
        const r = adapter.rectOf(w.frameGeometry);
        const cx = r.x + r.width / 2, cy = r.y + r.height / 2;
        const list = adapter.stacking();
        let best = null, bestD = 1e9;
        for (let i = 0; i < list.length; i++) {
            const o = list[i];
            // only windows you can see (not hidden, other activity, minimized)
            if (!o || adapter.sameWin(o, w) || !adapter.isEligible(o) || !adapter.visibleApp(o))
                continue;
            if (o.output && w.output && !adapter.sameOutput(o.output, w.output)) continue;
            const dist = S.distanceIn(dir, r, adapter.rectOf(o.frameGeometry), cx, cy);
            if (dist >= 0 && dist < bestD) { bestD = dist; best = o; }
        }
        return best;
    }

    function swapDirection(dir) {
        const w = adapter.activeWindow();
        if (!adapter.isEligible(w)) {
            D.info("swap-key", dir + ": active window not eligible " + describe(w));
            return;
        }
        const n = neighbourIn(w, dir);
        D.info("swap-key", dir + " mode " + (modes.tilingMode ? 2 : 1) + ": " + describe(w) +
                " -> " + (n ? describe(n) : "no neighbour"));
        if (n) swap.swapPlaces(w, n, null, null);
    }
    function describe(w) {
        try {
            const r = JSON.stringify(adapter.rectOf(w.frameGeometry));
            return String(w.resourceClass) + " " + r + (w.tile ? " [in KWin tile]" : "") +
                    (tiling.isTiled(w) ? " [tiled]" : "");
        } catch (e) { return "?"; }
    }
}
