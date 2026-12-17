import QtQuick

// Turns wheel events into whole steps. A mouse wheel notch is 120 units and
// one step; a touchpad sends many small deltas, which add up to steps at the
// same rate instead of each one counting. `cooldown` (ms) spaces steps out
// and drops what arrives in between, so a touchpad flick (with momentum)
// moves one step rather than flying past.
//
//   WheelSteps { id: steps; cooldown: 250 }
//   onWheel: (w) => { const n = steps.take(w); if (n) move(n); }   // n > 0: up
QtObject {
    id: steps

    property int notch: 120
    property int cooldown: 0

    property real _acc: 0
    property double _last: 0
    property double _seen: 0

    function take(w) {
        const now = Date.now();
        if (now - _seen > 400) _acc = 0;          // a new gesture starts fresh
        _seen = now;
        const d = w.angleDelta.y !== 0 ? w.angleDelta.y : w.pixelDelta.y * 2;
        if (cooldown > 0 && now - _last < cooldown) { _acc = 0; return 0; }
        _acc += d;
        let n = _acc > 0 ? Math.floor(_acc / notch) : Math.ceil(_acc / notch);
        if (n === 0) return 0;
        if (cooldown > 0) n = n > 0 ? 1 : -1;
        _acc = cooldown > 0 ? 0 : _acc - n * notch;
        _last = now;
        return n;
    }
}
