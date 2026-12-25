import QtQuick
import org.kde.kwin
import "../../code/debug.js" as D

// Runs a small script in Plasma (org.kde.PlasmaShell.evaluateScript). The only
// way this script writes to kwinrc: KConfig does the writing, never by hand.
// Every value in such a script has to go through JSON.stringify (quick.js).
QtObject {
    id: ps
    property DBusCall call: DBusCall {
        service: "org.kde.plasmashell"
        path: "/PlasmaShell"
        dbusInterface: "org.kde.PlasmaShell"
        method: "evaluateScript"
        // the call runs in the background: a failure only shows up here
        onFailed: D.error("plasma", "script not run (is plasmashell running?)", null)
    }
    // sends the script; false only if it could not even be sent (whether it
    // worked is reported by onFailed above)
    function run(js) {
        try {
            call.arguments = [js];
            call.call();
            return true;
        } catch (e) {
            D.error("plasma", "script not run", e);
            return false;
        }
    }
}
