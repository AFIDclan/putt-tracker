// =============================================================================
//  Putt Tracker – Garmin Connect IQ watch app
//  Target : Vivoactive 6 (390x390 round touchscreen, 1 side button)
//
//  SCREENS
//    WaitView   – shown on launch; waits for phone "start_session" message
//                 or a tap/button press to start in standalone mode
//    MakesView  – primary screen during a session
//                   swipe UP   = +1 make (wraps batchSize -> 0)
//                   swipe DOWN = -1 make (wraps 0 -> batchSize)
//                   tap anywhere except LOG zone = +1 make
//                   tap LOG zone (bottom ~20%) = commit batch
//                   side button = open distance picker
//    DistView   – distance picker (pushed on top of MakesView)
//                   swipe UP / tap top-third  = bigger distance
//                   swipe DOWN / tap bot-third = smaller distance
//                   tap middle / side button   = confirm & return
//                   BACK gesture              = cancel & return
// =============================================================================

import Toybox.Application;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// ── Session model ─────────────────────────────────────────────────────────────
class SessionModel {
    var batches   as Lang.Array  = [] as Lang.Array;
    var batchSize as Lang.Number = 10;
    var makes     as Lang.Number = 0;

    function initialize() { batches = [] as Lang.Array; }

    function commitBatch() as Void {
        var data = {
            "type"   => "batch",
            "makes"  => makes,
            "throws" => batchSize
        };
        batches.add({
            "makes"  => makes,
            "throws" => batchSize
        });
        makes = 0;
        // Send batch to the Flutter phone app via Garmin Connect Mobile
        Communications.transmit(data, null, new TransmitListener());
    }

    function _onTransmit(responseCode, data) as Void {
        // no-op
    }

    function totalThrows() as Lang.Number { return batches.size() * batchSize; }

    function totalMakes() as Lang.Number {
        var t = 0;
        for (var i = 0; i < batches.size(); i++) {
            t += (batches[i] as Lang.Dictionary)["makes"] as Lang.Number;
        }
        return t;
    }

    function makePct() as Lang.Float {
        var tt = totalThrows();
        return tt == 0 ? 0.0f : totalMakes().toFloat() / tt.toFloat() * 100.0f;
    }
}

// ── App ───────────────────────────────────────────────────────────────────────
class PuttTrackerApp extends Application.AppBase {
    hidden var _model as SessionModel;

    function initialize() {
        AppBase.initialize();
        _model = new SessionModel();
    }

    function onStart(state as Lang.Dictionary?) as Void {
        // Listen for {"type":"start_session"} from the Flutter companion app
        // via Garmin Connect Mobile proxy
        Communications.registerForPhoneAppMessages(method(:onPhoneMessage));
    }

    function onStop(state as Lang.Dictionary?) as Void {}

    // Called when the Flutter phone app sends a message
    function onPhoneMessage(msg as Communications.PhoneAppMessage) as Void {
        var data = msg.data;
        if (data instanceof Lang.Dictionary) {
            var t = data["type"];
            if (t != null && t.equals("start_session")) {
                _model = new SessionModel();
                var batchSize = data["batchSize"];
                if (batchSize != null) {
                    _model.batchSize = batchSize as Lang.Number;
                }
                WatchUi.switchToView(
                    new MakesView(_model),
                    new MakesDelegate(_model),
                    WatchUi.SLIDE_LEFT
                );
            } else if (t != null && t.equals("sync_batch_size")) {
                var batchSize = data["batchSize"];
                if (batchSize != null) {
                    _model.batchSize = batchSize as Lang.Number;
                    if (_model.makes > _model.batchSize) {
                        _model.makes = _model.batchSize;
                    }
                    WatchUi.requestUpdate();
                }
            }
        }
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new WaitView(_model), new WaitDelegate(_model)];
    }
}

// ── WaitView ──────────────────────────────────────────────────────────────────
// Shows on launch; tap or phone message starts the session.
class WaitView extends WatchUi.View {
    var model as SessionModel;
    function initialize(m as SessionModel) { View.initialize(); model = m; }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        var cx = dc.getWidth()  / 2;
        var cy = dc.getHeight() / 2;

        dc.setColor(0x00CC55, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy - 70, Graphics.FONT_MEDIUM,
            "PUTT TRACKER", Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy - 24, Graphics.FONT_TINY,
            "Open Putt Tracker on", Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(cx, cy,  Graphics.FONT_TINY,
            "your phone & start a", Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(cx, cy + 24, Graphics.FONT_TINY,
            "session to sync.", Graphics.TEXT_JUSTIFY_CENTER);

    }
}

// Phone message is the only way to start – no solo mode
class WaitDelegate extends WatchUi.BehaviorDelegate {
    var model as SessionModel;
    function initialize(m as SessionModel) { BehaviorDelegate.initialize(); model = m; }

    function onKey(keyEvent as WatchUi.KeyEvent) as Lang.Boolean {
        if (keyEvent.getKey() == WatchUi.KEY_ESC) {
            return false;
        }
        System.exit();
        return true;
    }
}

// ── MakesView ─────────────────────────────────────────────────────────────────
class MakesView extends WatchUi.View {
    var model as SessionModel;
    function initialize(m as SessionModel) { View.initialize(); model = m; }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var w  = dc.getWidth();
        var h  = dc.getHeight();
        var cx = w / 2;

        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, 40, Graphics.FONT_XTINY,
            "swipe to count makes",
            Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(cx, 58, Graphics.FONT_XTINY,
            "side button = exit",
            Graphics.TEXT_JUSTIFY_CENTER);

        // ── makes number (large, colour-coded) ───────────────────────────
        var pct = model.makes.toFloat() / model.batchSize.toFloat() * 100.0f;
        var col = pct >= 70.0f ? Graphics.COLOR_GREEN
                : pct >= 50.0f ? Graphics.COLOR_YELLOW
                : Graphics.COLOR_WHITE;
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, 102, Graphics.FONT_NUMBER_HOT,
            model.makes.toString(), Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, 226, Graphics.FONT_SMALL,
            "of " + model.batchSize.toString() + " throws",
            Graphics.TEXT_JUSTIFY_CENTER);

        if (model.batches.size() > 0) {
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, 268, Graphics.FONT_XTINY,
                model.batches.size().toString() + " batches  " +
                model.makePct().format("%.0f") + "%",
                Graphics.TEXT_JUSTIFY_CENTER);
        }

        // ── SUBMIT bar (full-width green, bottom 86px) ────────────────────
        var barY = h - 86;
        dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(0, barY, w, 86, 20);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, barY + 22, Graphics.FONT_MEDIUM,
            "SUBMIT", Graphics.TEXT_JUSTIFY_CENTER);
    }
}

class MakesDelegate extends WatchUi.BehaviorDelegate {
    var model as SessionModel;

    function initialize(m as SessionModel) { BehaviorDelegate.initialize(); model = m; }

    // Swipe up = +1, down = -1 (both wrap)
    function onSwipe(e as WatchUi.SwipeEvent) as Lang.Boolean {
        var dir = e.getDirection();
        if (dir == WatchUi.SWIPE_UP) {
            model.makes = (model.makes + 1) % (model.batchSize + 1);
            WatchUi.requestUpdate();
            return true;
        }
        if (dir == WatchUi.SWIPE_DOWN) {
            model.makes = model.makes > 0 ? model.makes - 1 : model.batchSize;
            WatchUi.requestUpdate();
            return true;
        }
        return false;
    }

    // Side button opens an exit confirmation screen.
    function onKey(keyEvent as WatchUi.KeyEvent) as Lang.Boolean {
        if (keyEvent.getKey() == WatchUi.KEY_ESC) {
            return false;
        }
        var ev = new ExitView();
        WatchUi.pushView(ev, new ExitDelegate(), WatchUi.SLIDE_UP);
        return true;
    }

    // Tap bottom 86px = SUBMIT; tap anywhere else = +1 make
    function onTap(e as WatchUi.ClickEvent) as Lang.Boolean {
        var h = System.getDeviceSettings().screenHeight;
        var y = e.getCoordinates()[1];
        if (y > h - 86) {
            model.commitBatch();
        } else {
            model.makes = (model.makes + 1) % (model.batchSize + 1);
        }
        WatchUi.requestUpdate();
        return true;
    }

    // Don't exit the app on BACK while in a session
    function onBack() as Lang.Boolean { return true; }
}

// ── ExitView ──────────────────────────────────────────────────────────────────
class ExitView extends WatchUi.View {
    function initialize() { View.initialize(); }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var w  = dc.getWidth();
        var h  = dc.getHeight();
        var cx = w / 2;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, 54, Graphics.FONT_SMALL,
            "Exit Watch App?",
            Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, 96, Graphics.FONT_XTINY,
            "Phone session keeps running.",
            Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(cx, 116, Graphics.FONT_XTINY,
            "Nothing is auto-saved.",
            Graphics.TEXT_JUSTIFY_CENTER);

        var backY = h - 158;
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(18, backY, w - 36, 52, 14);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, backY + 12, Graphics.FONT_SMALL,
            "BACK",
            Graphics.TEXT_JUSTIFY_CENTER);

        var exitY = h - 86;
        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(0, exitY, w, 86, 20);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, exitY + 22, Graphics.FONT_MEDIUM,
            "EXIT APP",
            Graphics.TEXT_JUSTIFY_CENTER);
    }
}

class ExitDelegate extends WatchUi.BehaviorDelegate {
    function initialize() { BehaviorDelegate.initialize(); }

    function onKey(keyEvent as WatchUi.KeyEvent) as Lang.Boolean {
        if (keyEvent.getKey() == WatchUi.KEY_ESC) {
            WatchUi.popView(WatchUi.SLIDE_DOWN);
            return true;
        }
        System.exit();
        return true;
    }

    function onTap(e as WatchUi.ClickEvent) as Lang.Boolean {
        var h = System.getDeviceSettings().screenHeight;
        var y = e.getCoordinates()[1];
        if (y > h - 86) {
            System.exit();
        } else if (y > h - 158) {
            WatchUi.popView(WatchUi.SLIDE_DOWN);
        }
        return true;
    }

    function onBack() as Lang.Boolean {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        return true;
    }
}

// ── No-op listener used when transmitting batch data to phone ─────────────────
class TransmitListener extends Communications.ConnectionListener {
    function onComplete() as Void {
        // no-op
    }
}