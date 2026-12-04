// OREZ Motion: a window rises into place when it opens (grows from 90 %, fades in, lifts 24 px) and sinks away when it closes.
// Modelled on KWin's own "scale" effect; it takes that effect's place (same exclusive category), so only one of them runs.
"use strict";

const skip = ["ksmserver ksmserver", "ksmserver-logout-greeter ksmserver-logout-greeter", "ksplashqml ksplashqml", "spectacle spectacle", "spectacle org.kde.spectacle"];

class OrezMotion {
    constructor() {
        effect.configChanged.connect(this.load.bind(this));
        effect.animationEnded.connect(this.tidy.bind(this));
        effects.windowAdded.connect(this.added.bind(this));
        effects.windowClosed.connect(this.closed.bind(this));
        effects.windowDataChanged.connect(this.dataChanged.bind(this));
        this.load();
    }
    load() { this.inMs = animationTime(320); this.outMs = animationTime(220); }
    static wanted(w) {
        if (effects.hasActiveFullScreenEffect) { return false; }
        if (skip.indexOf(w.windowClass) !== -1) { return false; }
        if (w.hasDecoration) { return true; }
        if (!w.managed) { return false; }
        if (w.popupWindow || w.outline) { return false; }
        return w.normalWindow || w.dialog;
    }
    force(w, on) { w.setData(Effect.WindowForceBackgroundContrastRole, on ? true : null); w.setData(Effect.WindowForceBlurRole, on ? true : null); }
    tidy(w) { this.force(w, false); }
    added(w) {
        if (!OrezMotion.wanted(w) || !w.visible || effect.isGrabbed(w, Effect.WindowAddedGrabRole)) { return; }
        this.force(w, true);
        w.orezIn = animate({ window: w, curve: QEasingCurve.OutCubic, duration: this.inMs, animations: [
            { type: Effect.Scale, from: 0.9, to: 1.0 },
            { type: Effect.Opacity, from: 0.0, to: 1.0 },
            { type: Effect.Translation, from: { value1: 0, value2: 24 }, to: { value1: 0, value2: 0 } }
        ] });
    }
    closed(w) {
        if (!OrezMotion.wanted(w) || !w.visible || effect.isGrabbed(w, Effect.WindowClosedGrabRole)) { return; }
        if (w.orezIn) { cancel(w.orezIn); delete w.orezIn; }
        this.force(w, true);
        w.orezOut = animate({ window: w, curve: QEasingCurve.InCubic, duration: this.outMs, animations: [
            { type: Effect.Scale, from: 1.0, to: 0.93 },
            { type: Effect.Opacity, from: 1.0, to: 0.0 },
            { type: Effect.Translation, from: { value1: 0, value2: 0 }, to: { value1: 0, value2: 16 } }
        ] });
    }
    dataChanged(w, role) {
        if (role === Effect.WindowAddedGrabRole && w.orezIn && effect.isGrabbed(w, role)) { cancel(w.orezIn); delete w.orezIn; this.force(w, false); }
        if (role === Effect.WindowClosedGrabRole && w.orezOut && effect.isGrabbed(w, role)) { cancel(w.orezOut); delete w.orezOut; this.force(w, false); }
    }
}
new OrezMotion();
