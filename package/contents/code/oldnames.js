.pragma library
// What this script was called before (newest first). The only place in the
// code where the old names are allowed: moving over needs them.
//   plugin    id in kwinrc, as in <plugin>Enabled
//   file      the settings file in ~/.config
//   prefix    how the ids of its keyboard actions start
//   name      what people know it as
//   allKeys   it had every action of today: no key there means "taken away on
//             purpose", not "did not exist yet"
var SCRIPTS = [
    { plugin: "ksnapunity", file: "/ksnapunity.ini", prefix: "KSnapUnity",
      name: "KSnapUnity", allKeys: true },
    { plugin: "kdesnaplayout", file: "/kde-snaplayout.ini", prefix: "KDESnapLayout",
      name: "KDE Snap Layout", allKeys: false }
];
var PREFIX = "KWinManager";          // today's action ids start with this

function byPlugin(plugin) {
    for (let i = 0; i < SCRIPTS.length; i++) if (SCRIPTS[i].plugin === plugin) return SCRIPTS[i];
    return null;
}

// today's action id -> the id it had in the old script
function oldActionId(id, script) { return script.prefix + String(id).slice(PREFIX.length); }

// an action of ours, today's or an old one: no stranger when keys are compared
function isOurs(actionId) {
    const id = String(actionId);
    return id.indexOf(PREFIX) === 0 ||
            SCRIPTS.some(function (s) { return id.indexOf(s.prefix) === 0; });
}
