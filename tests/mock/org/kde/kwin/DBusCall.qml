import QtQuick
// test stand-in for KWin's DBusCall: kglobalaccel is answered by the fake
// table in Workspace; every other call (plasmashell) is only recorded
QtObject {
    id: c
    property string service
    property string path
    property string dbusInterface
    property string method
    property var arguments: []
    property int calls: 0
    property var lastArguments: []
    signal finished(var reply)
    signal failed()
    // like the real one: every call() goes out with the arguments it had then
    property var sent: []
    property Timer t: Timer {
        interval: 1
        onTriggered: {
            const list = c.sent; c.sent = [];
            list.forEach(function (one) {
                if (one.service === "org.kde.kglobalaccel") Workspace.dbusAnswer(one);
                else Workspace.otherCall(one);
            });
        }
    }
    function call() {
        // c.arguments: a bare `arguments` would be the ones of this function
        const args = Array.from(c.arguments).map(function (a) {
            return a && typeof a === "object" && a.length !== undefined ? Array.from(a) : a; });
        calls++; lastArguments = args;
        sent = sent.concat([{ service: service, method: method, arguments: args,
            finished: function (r) { c.finished(r); }, failed: function () { c.failed(); } }]);
        t.restart();
    }
}
