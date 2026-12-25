.pragma library
// Small color helpers (no Qt objects, testable on their own).

function luma(c) { return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b; }

function mix(a, b, t) {
    return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
}
