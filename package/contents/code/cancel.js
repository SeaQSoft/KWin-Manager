.pragma library
// Esc while dragging or resizing: KWin puts the window back where it started
// and then sends the very same "finished" signal as for a real drop. So a drop
// is a cancel when the window is back at its start but the cursor is not.
// No KWin here: tests/test_units.py checks it.

function same(a, b, tol) {
    return Math.abs(a.x - b.x) <= tol && Math.abs(a.y - b.y) <= tol &&
           Math.abs(a.width - b.width) <= tol && Math.abs(a.height - b.height) <= tol;
}

// moving: now = window now, start = window at the start of the drag,
// seen = where the drag last had it (it really went somewhere),
// cursor / cursorStart = pointer now and at the start
function dragCancelled(now, start, seen, cursor, cursorStart, minPx, tol) {
    if (!now || !start || !seen || !cursor || !cursorStart) return false;
    const moved = Math.abs(cursor.x - cursorStart.x) + Math.abs(cursor.y - cursorStart.y) > minPx;
    return moved && !same(seen, start, tol) && same(now, start, tol);
}

// resizing: last = the last size KWin reported during the resize
function resizeCancelled(now, start, last, tol) {
    if (!now || !start || !last || same(last, start, tol)) return false;
    return same(now, start, tol);
}
