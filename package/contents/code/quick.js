.pragma library
// Builds the small Plasma script that writes the quick menu values into kwinrc.
// Every value goes through JSON.stringify, so quotes or a backslash in a key
// name (e.g. Ctrl+Alt+\) can not break the script.

function writeScript(values, modeKey) {
    let s = "var c = ConfigFile('kwinrc'); c.group = 'Script-kwinmanager';";
    for (let k in values)
        s += " c.writeEntry(" + JSON.stringify(k) + ", " + JSON.stringify(String(values[k])) + ");";
    s += " c.writeEntry('ModeKey', " + JSON.stringify(String(modeKey || "")) + ");";
    return s;
}
