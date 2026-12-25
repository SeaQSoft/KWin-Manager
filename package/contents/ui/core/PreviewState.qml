import QtQuick

// The one preview box. The snap bar, the screen edges and swapping each say
// what they would show; the first one that has something wins:
// a hovered bar zone > an active screen edge > a swap target.
// A wish may come without a rect ("this is mine, but show nothing") - then
// nothing below it shows either, e.g. a bar zone with the preview switched off.
QtObject {
    id: preview

    readonly property var order: ["bar", "edge", "swap"]
    property var wishes: ({})                // source -> { rect } (no key: no wish)

    // what the overlay draws, in desktop coordinates. Kept while fading out, so
    // the box fades where it was; the overlay places it (see OverlayWindow).
    property rect rect: Qt.rect(0, 0, 0, 0)
    property bool visible: false

    function want(source, r) { wishes[source] = { rect: r || null }; refresh(); }
    function drop(source) {
        if (!(source in wishes)) return;
        delete wishes[source];
        refresh();
    }
    function clear() { wishes = ({}); refresh(); }

    function refresh() {
        const source = order.find((s) => s in wishes);
        const r = source ? wishes[source].rect : null;
        if (r) rect = Qt.rect(r.x, r.y, r.width, r.height);
        visible = !!r;
    }
}
