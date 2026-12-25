.pragma library
// Central logging. Errors always go to the journal; details only when
// "debugLog" is on (kwinmanager.ini: debugLog=true).
// Read with: journalctl --user -f | grep 'KWin Manager'

var verbose = false;

function setVerbose(on) {
    if (verbose === !!on) return;
    verbose = !!on;
    console.warn(text("log", "details " + (verbose ? "on" : "off")));
}

function text(area, msg, err) {
    let s = "[KWin Manager] " + area + ": " + msg;
    if (err !== undefined && err !== null) s += " (" + String(err) + ")";
    return s;
}

// something went wrong but the script carries on
function error(area, msg, err) { console.warn(text(area, msg, err)); }

// once at start, only with details on: which version runs
function started(version) {
    if (verbose) console.warn(text("start", "version " + version));
}

// a decision worth tracing (target chosen, state change ...). Written as a
// warning on purpose: KWin lets only warnings of scripts through to the
// journal - info lines from a script never arrive there.
function info(area, msg) { if (verbose) console.warn(text(area, msg)); }

// an error that is expected now and then - `why` says when (a window that is
// just closing, a property an older KWin does not have). Real errors use
// error(). Only shown with debugLog=true.
function quiet(area, why, err) {
    if (verbose) console.warn(text(area, "ignored (" + why + ")", err));
}
