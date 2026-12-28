.pragma library
// Fixed numbers used in more than one place or worth a name. Settings the
// user can change live in defaults.js instead.

// the name, and the titles of our own windows (never snapped, tiled or swapped)
var APP_NAME = "KWin Manager";
var OVERLAY_TITLE = APP_NAME;
var OSD_TITLE = APP_NAME + " OSD";
var ASK_TITLE = APP_NAME + " Ask";
var OWN_TITLES = [OVERLAY_TITLE, OSD_TITLE, ASK_TITLE];

// KDE Store number of KWin Manager Glide (store.kde.org/p/<number>).
// Empty: the "Install Glide" button on the General page stays hidden.
var GLIDE_STORE_ID = "2385323";

// swapping windows
var SWAP_MIN_MOVE = 40;          // px the cursor has to travel before a drop can swap
var SWAP_STACKED_SHARE = 0.8;    // covered more than this at the start: stacked, no swap
var SWAP_CLEAN_TOL = 48;         // px: a swapped place this close to a half/edge snaps to it
var SWAP_CHECK_MS = 1000;        // a moment after a swap: did both windows get there?

// automatic tiling
var TILE_FORGET_GONE_MS = 10000; // a closed window's id is kept this long (close animation)
var RETILE_SOON_MS = 30;         // several changes in a row: arranged once
var KWIN_TILE_CHECK_MS = 400;    // KWin tiling: a moment after building, check the windows

// quick menu in kwinrc
var QUICK_WRITE_MS = 400;        // quick menu changes are written to kwinrc after this pause
var KWINRC_POLL_MS = 1000;       // how often kwinrc is looked at for quick menu changes
                                 // (one small file; the editor opens without delay)

// holding windows in place after the script moved them
var LATE_RETILE_MS = 350;        // apps place new windows a moment after they appear
var SETTLE_MS = 70;              // re-check a placed window this often ...
var SETTLE_TRIES = 6;            // ... this many times
var SETTLE_FREE_ROUNDS = 4;      // out of a KWin tile: watched at least this many rounds
var PLACE_AGAIN_MS = 50;         // after a snap: put it back if KWin moved it ...
var PLACE_AGAIN_TRIES = 10;      // ... this many times
var HOLD_USER_MS = 100;          // after a snap: a maximize later than this is the user's

// magnet and shaking free
var MAGNET_HOLD_MS = 120;        // pushing this long against an edge lets go
var SHAKE_PX = 90;               // a turn of the mouse counts after this many px
var SHAKE_WINDOW_MS = 1400;      // ... and only turns within this time count
var STICKY_TURN_MS = 250;        // sticky edges: a turn counts only this soon after the last

// tolerances (KWin and apps round sizes, decorations add a pixel here and there)
var SAME_RECT_PX = 3;            // two rects count as the same place
var SAME_PLACE_PX = 2;           // a window is still on its start place (swapping)
var DOCKED_PX = 4;               // a window touches an edge of the work area
var SCREEN_TOUCH_PX = 2;         // another screen continues at this edge
var STICKY_LINE_PX = 2;          // two window edges are on one line (sticky edges)
var KWIN_TILE_FIT_PX = 6;        // a window still sits in its KWin tile (gaps, borders)

// start-up and timing
var CANCEL_PX = 8;               // Esc: the cursor is further than this from where the drag began
var FRAME_MS = 16;               // one screen frame: live resizing follows at most this often
var STICKY_FRAME_MS = 8;         // neighbours follow a resize this often (keeps up at 120/144 Hz)
var STARTUP_SETTLE_MS = 400;     // give KWin a moment after startup / a reload
var MIGRATE_DELAY_MS = 2500;     // the old script is taken over once KWin is up
