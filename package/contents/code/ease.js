.pragma library
// The motion curves of "Animate windows" (General → Motion), in the order of
// the list there. The same six as the snap bar's motion. KWin Manager Glide
// carries the same table (glide/.../main.js, Curve), so both move alike.
//   at(style, p): progress 0..1 -> eased 0..1 (Bouncy overshoots a little)
var NAMES = ["Smooth", "Quick", "Bouncy", "Dynamic", "Soft", "Linear"];
var COUNT = NAMES.length;

function clamp01(p) { return Math.min(1, Math.max(0, p)); }
var FN = [
    function (p) { return 1 - Math.pow(1 - p, 3); },                       // OutCubic
    function (p) { return 1 - Math.pow(1 - p, 4); },                       // OutQuart
    function (p) { const c = 1.70158, q = p - 1;                           // OutBack
                   return 1 + (c + 1) * q * q * q + c * q * q; },
    function (p) { return p >= 1 ? 1 : 1 - Math.pow(2, -10 * p); },        // OutExpo
    function (p) { return p < 0.5 ? 2 * p * p : 1 - Math.pow(2 - 2 * p, 2) / 2; },  // InOutQuad
    function (p) { return p; }                                             // Linear
];
function style(s) { const i = Math.round(Number(s)); return i >= 0 && i < COUNT ? i : 0; }
function at(s, p) { return FN[style(s)](clamp01(p)); }
