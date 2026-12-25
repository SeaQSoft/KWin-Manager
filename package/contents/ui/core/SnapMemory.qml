import QtQuick

// Windows the script snapped, by window id: { w, h: size before the snap,
// rect: where it was snapped }. A window keeps its record only while it still
// sits on that place; pulled out again it gets its old size back.
// Only through the functions below - `records` itself is nobody else's.
QtObject {
    id: snaps
    readonly property var records: ({})

    function key(w) { return String(w.internalId); }
    function get(w) { return w ? records[key(w)] || null : null; }
    function byId(id) { return records[id] || null; }
    function set(w, rec) { records[key(w)] = rec; }
    function setId(id, rec) { records[id] = rec; }
    function remove(w) { if (w) delete records[key(w)]; }
    function removeId(id) { delete records[id]; }
    function clear() { for (const id in records) delete records[id]; }
}
