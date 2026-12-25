.pragma library
// Shaking the mouse (quick back and forth) lets windows go.

// Shaking, but only counted when it is quick and clear: a turn is a change
// of direction after at least `threshold` px; `windowMs` keeps only recent
// turns. A fast pull in one direction never counts, however far it goes.
// turnMs (optional): a turn only counts when it came this quickly after the
// one before - a calm resize back and forth is no shake, however far it goes.
// s: from newShake(start position)
function shakeTimed(s, value, threshold, now, windowMs, turnMs) {
    if (s.dir === 0) {
        if (Math.abs(value - s.ext) >= threshold) {
            s.dir = value > s.ext ? 1 : -1; s.ext = value; s.at = now;
        }
    } else if (s.dir > 0) {
        if (value > s.ext) s.ext = value;
        else if (s.ext - value >= threshold) turn(s, -1, value, now, turnMs);
    } else {
        if (value < s.ext) s.ext = value;
        else if (value - s.ext >= threshold) turn(s, 1, value, now, turnMs);
    }
    while (s.times.length && now - s.times[0] > windowMs) s.times.shift();
    return s.times.length;
}
function turn(s, dir, value, now, turnMs) {
    if (turnMs && now - s.at > turnMs) s.times = [];      // too slow: start over
    else s.times.push(now);
    s.dir = dir; s.ext = value; s.at = now;
}

function newShake(v) { return { ext: v, dir: 0, times: [], at: 0 }; }
