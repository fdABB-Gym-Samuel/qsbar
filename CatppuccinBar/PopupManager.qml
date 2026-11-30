pragma Singleton

import Quickshell

// Tracks which detail popup is open so only one shows at a time.
Singleton {
    id: mgr

    // The currently-open popup instance, or null.
    property var current: null

    function toggle(p) { current = (current === p ? null : p); }
    function close(p) { if (current === p) current = null; }
    function closeAll() { current = null; }
}
