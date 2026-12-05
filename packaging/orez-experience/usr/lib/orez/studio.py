#!/usr/bin/env python3
"""OREZ Studio: every OREZ setting in one place (Meta+Comma).

Each control runs one ordinary OREZ command (orez-mood, orez-chime, orez-livewall, orez-game, orez-focus,
orez-hello, orez-greeter, orez-live set ...), so everything here can also be done from a terminal.
  orez-studio [page]            open (pages: look clock wallpaper sound games focus signin apps keys)
  orez-studio --snapshot DIR    save a picture of every page (for checking)
"""
import json, os, shutil, subprocess, sys, time
from PySide6.QtCore import Qt, QTimer, QPropertyAnimation, QEasingCurve, Property, QRectF, QSize
from PySide6.QtGui import QColor, QPainter, QFont, QPen, QBrush, QRadialGradient, QLinearGradient
from PySide6.QtWidgets import (QApplication, QWidget, QHBoxLayout, QVBoxLayout, QLabel, QPushButton, QStackedWidget,
                               QAbstractButton, QSlider, QLineEdit, QScrollArea, QFrame, QGridLayout, QSizePolicy)

HOME = os.path.expanduser('~')
STATE = os.path.join(os.environ.get('XDG_STATE_HOME', os.path.join(HOME, '.local/state')), 'orez')
CONF = os.path.join(os.environ.get('XDG_CONFIG_HOME', os.path.join(HOME, '.config')), 'orez')
RED = '#e0322b'


def have(c):
    return shutil.which(c) is not None


def out(cmd, t=5):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=t).stdout.strip()
    except Exception:
        return ''


def js(cmd, default=None):
    try:
        return json.loads(out(cmd))
    except Exception:
        return default if default is not None else {}


def spawn(cmd):
    try:
        subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    except Exception:
        pass


# ---------------------------------------------------------------- widgets
class Switch(QAbstractButton):
    """A pill switch that slides; white when on, like the Island's buttons."""
    def __init__(self, on=False, cb=None):
        super().__init__()
        self.setCheckable(True); self.setChecked(bool(on)); self.setCursor(Qt.PointingHandCursor)
        self._k = 1.0 if on else 0.0
        self.anim = QPropertyAnimation(self, b'k', self); self.anim.setDuration(220); self.anim.setEasingCurve(QEasingCurve.OutCubic)
        self.toggled.connect(self._go)
        if cb:
            self.toggled.connect(cb)
        self.setFixedSize(54, 30)

    def _go(self, on):
        self.anim.stop(); self.anim.setStartValue(self._k); self.anim.setEndValue(1.0 if on else 0.0); self.anim.start()

    def set(self, on):
        self.blockSignals(True); self.setChecked(bool(on)); self._k = 1.0 if on else 0.0; self.update(); self.blockSignals(False)

    def getk(self):
        return self._k

    def setk(self, v):
        self._k = v; self.update()
    k = Property(float, getk, setk)

    def paintEvent(self, e):
        p = QPainter(self); p.setRenderHint(QPainter.Antialiasing)
        r = QRectF(1, 1, self.width() - 2, self.height() - 2)
        c0, c1 = QColor(40, 40, 44), QColor(242, 242, 242)
        bg = QColor(int(c0.red() + (c1.red() - c0.red()) * self._k), int(c0.green() + (c1.green() - c0.green()) * self._k), int(c0.blue() + (c1.blue() - c0.blue()) * self._k))
        p.setPen(QPen(QColor(255, 255, 255, 90), 1.2)); p.setBrush(bg); p.drawRoundedRect(r, r.height() / 2, r.height() / 2)
        d = r.height() - 8; x = r.x() + 4 + (r.width() - d - 8) * self._k
        p.setPen(Qt.NoPen); p.setBrush(QColor(10, 10, 12) if self._k > 0.5 else QColor(235, 235, 235)); p.drawEllipse(QRectF(x, r.y() + 4, d, d))


class Seg(QWidget):
    """Segmented choice: a row of pills, one is white."""
    def __init__(self, items, cur, cb):
        super().__init__()
        h = QHBoxLayout(self); h.setContentsMargins(0, 0, 0, 0); h.setSpacing(6); self.b = {}; self.cb = cb
        for key, label in items:
            b = QPushButton(label); b.setCursor(Qt.PointingHandCursor); b.setObjectName('seg'); b.clicked.connect(lambda _=False, k=key: self.pick(k, True))
            h.addWidget(b); self.b[key] = b
        self.pick(cur, False)

    def pick(self, key, fire):
        for k, b in self.b.items():
            b.setProperty('on', k == key); b.style().unpolish(b); b.style().polish(b)
        if fire and self.cb:
            self.cb(key)


class Swatch(QAbstractButton):
    def __init__(self, name, colour, cb):
        super().__init__(); self.name = name; self.c = QColor(colour) if colour else None; self.on = False
        self.setFixedSize(42, 42); self.setCursor(Qt.PointingHandCursor); self.setToolTip(name.title()); self.clicked.connect(lambda: cb(name))

    def paintEvent(self, e):
        p = QPainter(self); p.setRenderHint(QPainter.Antialiasing); r = QRectF(5, 5, 32, 32)
        if self.on:
            p.setPen(QPen(QColor(255, 255, 255), 2)); p.setBrush(Qt.NoBrush); p.drawEllipse(QRectF(1.5, 1.5, 39, 39))
        if self.c:
            g = QRadialGradient(r.center().x() - 5, r.center().y() - 6, 22); g.setColorAt(0, self.c.lighter(135)); g.setColorAt(1, self.c.darker(115))
            p.setPen(Qt.NoPen); p.setBrush(g); p.drawEllipse(r)
        else:
            p.setPen(QPen(QColor(255, 255, 255, 120), 1.5)); p.setBrush(QColor(24, 24, 26)); p.drawEllipse(r); p.drawLine(12, 30, 30, 12)


class Moon(QWidget):
    """The header's moon: white, with a red rim during the first five minutes of the hour."""
    def __init__(self):
        super().__init__(); self.setFixedSize(46, 46); t = QTimer(self); t.timeout.connect(self.update); t.start(20000)

    def paintEvent(self, e):
        p = QPainter(self); p.setRenderHint(QPainter.Antialiasing)
        red = time.localtime().tm_min < 5
        g = QRadialGradient(23, 23, 22); g.setColorAt(0.55, QColor(224, 50, 43, 150) if red else QColor(255, 255, 255, 60)); g.setColorAt(1, QColor(0, 0, 0, 0))
        p.setPen(Qt.NoPen); p.setBrush(g); p.drawEllipse(0, 0, 46, 46)
        p.setBrush(QColor(RED) if red else QColor(240, 238, 232)); p.drawEllipse(QRectF(11, 11, 24, 24))
        p.setBrush(QColor(0, 0, 0, 55)); p.drawEllipse(QRectF(16, 15, 6, 5)); p.drawEllipse(QRectF(24, 24, 4, 4))


CSS = """
QWidget#win{background:qlineargradient(x1:0,y1:0,x2:1,y2:1,stop:0 #141416,stop:1 #09090a)}
QWidget#side{background:rgba(255,255,255,0.03);border-right:1px solid #232326}
QLabel{color:#f2f2f2;font-size:13px} QLabel#sub{color:#8d8d92;font-size:12px} QLabel#h1{font-size:24px;font-weight:600}
QLabel#h2{color:#bdbdc2;font-size:12px;letter-spacing:3px;font-weight:600} QLabel#brand{font-size:17px;font-weight:700;letter-spacing:4px}
QFrame#card{background:rgba(255,255,255,0.045);border:1px solid rgba(255,255,255,0.10);border-radius:18px}
QPushButton{background:transparent;color:#e6e6e6;border:1px solid rgba(255,255,255,0.45);border-radius:15px;padding:6px 14px;font-size:12px}
QPushButton:hover{background:rgba(255,255,255,0.12)}
QPushButton#nav{border:none;border-radius:12px;text-align:left;padding:10px 14px;font-size:14px;color:#b8b8bd}
QPushButton#nav:hover{background:rgba(255,255,255,0.06)}
QPushButton#nav[on="true"]{background:rgba(255,255,255,0.11);color:#ffffff}
QPushButton#seg[on="true"],QPushButton#main{background:#f2f2f2;color:#0a0a0a;border-color:#ffffff}
QPushButton#red{border-color:#e0322b;color:#ff6b63}
QLineEdit{background:#1b1b1e;color:#f2f2f2;border:1px solid #3a3a3e;border-radius:12px;padding:6px 10px;font-size:13px}
QSlider::groove:horizontal{height:6px;background:#2a2a2e;border-radius:3px}
QSlider::sub-page:horizontal{background:#f2f2f2;border-radius:3px}
QSlider::handle:horizontal{width:18px;margin:-7px 0;border-radius:9px;background:#f2f2f2}
QScrollArea{background:transparent;border:none} QScrollBar:vertical{width:8px;background:transparent} QScrollBar::handle:vertical{background:#333;border-radius:4px}
"""

PAGES = [('look', '◐  Look'), ('clock', '◷  Clock'), ('wallpaper', '❀  Wallpaper'), ('sound', '♪  Sound'),
         ('games', '▶  Games'), ('focus', '◎  Focus'), ('signin', '⌂  Sign-in'), ('apps', '▣  Apps'), ('keys', '⌘  Shortcuts')]
ACCENTS = [('none', None), ('ivory', '#ECE6DA'), ('sakura', '#F2A7BB'), ('moon', '#D2353F'), ('jade', '#4FB38A'), ('ink', '#5B8DEF'), ('amber', '#E8A33D'), ('violet', '#A07CF0')]


class Studio(QWidget):
    def __init__(self, first='look'):
        super().__init__(); self.setObjectName('win'); self.setWindowTitle('OREZ Studio'); self.setStyleSheet(CSS); self.resize(980, 680)
        self.state = self.read()
        h = QHBoxLayout(self); h.setContentsMargins(0, 0, 0, 0); h.setSpacing(0)
        side = QWidget(); side.setObjectName('side'); side.setFixedWidth(230); sv = QVBoxLayout(side); sv.setContentsMargins(16, 20, 16, 16); sv.setSpacing(4)
        top = QHBoxLayout(); top.addWidget(Moon()); bl = QVBoxLayout(); bl.setSpacing(0); b = QLabel('OREZ'); b.setObjectName('brand'); bl.addWidget(b)
        s = QLabel('Studio'); s.setObjectName('sub'); bl.addWidget(s); top.addLayout(bl); top.addStretch(1); sv.addLayout(top); sv.addSpacing(18)
        self.stack = QStackedWidget(); self.nav = {}
        for key, label in PAGES:
            nb = QPushButton(label); nb.setObjectName('nav'); nb.setCursor(Qt.PointingHandCursor); nb.clicked.connect(lambda _=False, k=key: self.go(k)); sv.addWidget(nb); self.nav[key] = nb
            page = getattr(self, 'page_' + key)()
            sc = QScrollArea(); sc.setWidgetResizable(True); sc.setWidget(page); page.setObjectName('win'); self.stack.addWidget(sc)
        sv.addStretch(1)
        v = QLabel(self.version()); v.setObjectName('sub'); sv.addWidget(v)
        h.addWidget(side); h.addWidget(self.stack, 1)
        self.go(first if first in self.nav else 'look')

    # ------------------------------------------------------------ state
    def read(self):
        st = {}
        st['opts'] = js([sys.executable, '/usr/lib/orez/live.py', 'opts']) or {}
        st['mood'] = js(['orez-mood', 'get'], {'mood': 'night', 'accent': 'none'}) if have('orez-mood') else {'mood': 'night', 'accent': 'none'}
        st['chime'] = js(['orez-chime', 'get'], {'on': True, 'sound': 'bell', 'volume': 55}) if have('orez-chime') else {'on': True, 'sound': 'bell', 'volume': 55}
        st['welcome'] = js(['orez-hello', 'get'], {'on': True, 'sound': True, 'name': ''}) if have('orez-hello') else {'on': True, 'sound': True, 'name': ''}
        st['game'] = js(['orez-game', 'status'], {}) if have('orez-game') else {}
        st['greeter'] = 'orez-glass' in out(['orez-greeter', 'status']) if have('orez-greeter') else False
        rc = os.path.join(HOME, '.config/plasma-org.kde.plasma.desktop-appletsrc'); txt = ''
        try:
            txt = open(rc).read()
        except Exception:
            pass
        st['live'] = 'wallpaperplugin=org.orez.live' in txt
        sc = [l.split('=', 1)[1] for l in txt.splitlines() if l.startswith('Scene=')]
        st['scene'] = sc[-1] if (sc and st['live']) else 'off'
        st['touch'] = 'Touch=false' not in txt
        st['redmoon'] = not os.path.exists(os.path.join(CONF, 'redmoon'))
        return st

    def version(self):
        v = out(['dpkg-query', '-W', '-f', '${Version}', 'orez-experience'])
        return 'OREZ ' + (v.split('-')[0] if v else '3.7')

    def go(self, key):
        for k, b in self.nav.items():
            b.setProperty('on', k == key); b.style().unpolish(b); b.style().polish(b)
        self.stack.setCurrentIndex([k for k, _ in PAGES].index(key))

    # ------------------------------------------------------------ page parts
    def page(self, title, sub):
        w = QWidget(); v = QVBoxLayout(w); v.setContentsMargins(34, 28, 34, 28); v.setSpacing(14)
        t = QLabel(title); t.setObjectName('h1'); v.addWidget(t)
        s = QLabel(sub); s.setObjectName('sub'); s.setWordWrap(True); v.addWidget(s); v.addSpacing(6)
        w.v = v
        return w

    def card(self, page, head=None):
        if head:
            l = QLabel(head.upper()); l.setObjectName('h2'); page.v.addWidget(l)
        c = QFrame(); c.setObjectName('card'); cv = QVBoxLayout(c); cv.setContentsMargins(18, 10, 18, 10); cv.setSpacing(0); page.v.addWidget(c)
        return cv

    def row(self, cv, title, sub, control):
        if cv.count():
            ln = QFrame(); ln.setFixedHeight(1); ln.setStyleSheet('background:rgba(255,255,255,0.07)'); cv.addWidget(ln)
        r = QWidget(); h = QHBoxLayout(r); h.setContentsMargins(0, 10, 0, 10); h.setSpacing(16)
        tv = QVBoxLayout(); tv.setSpacing(2); a = QLabel(title); tv.addWidget(a)
        if sub:
            b = QLabel(sub); b.setObjectName('sub'); b.setWordWrap(True); tv.addWidget(b)
        h.addLayout(tv, 1)
        if control is not None:
            h.addWidget(control, 0, Qt.AlignRight | Qt.AlignVCenter)
        cv.addWidget(r)
        return r

    def btn(self, text, cmd=None, cb=None, kind=None):
        b = QPushButton(text); b.setCursor(Qt.PointingHandCursor)
        if kind:
            b.setObjectName(kind)
        b.clicked.connect(cb if cb else (lambda: spawn(cmd)))
        return b

    def pair(self, *ws):
        w = QWidget(); h = QHBoxLayout(w); h.setContentsMargins(0, 0, 0, 0); h.setSpacing(8)
        for x in ws:
            h.addWidget(x)
        return w

    def opt(self, key):
        return lambda on: spawn([sys.executable, '/usr/lib/orez/live.py', 'set', key, 'on' if on else 'off'])

    # ------------------------------------------------------------ pages
    def page_look(self):
        p = self.page('Look', 'How OREZ feels. A mood changes the motion, the glass, the bell and the wallpaper together.')
        cv = self.card(p, 'Mood')
        self.row(cv, 'Mood', 'Night: the full OREZ look.  Calm: slower and warmer, a singing-bowl bell.  Lite: still wallpaper, no blur, quick motion, for when the PC is busy.',
                 Seg([('night', 'Night'), ('calm', 'Calm'), ('lite', 'Lite')], self.state['mood'].get('mood', 'night'), lambda k: spawn(['orez-mood', k])))
        cv = self.card(p, 'Accent colour')
        w = QWidget(); h = QHBoxLayout(w); h.setContentsMargins(0, 8, 0, 8); h.setSpacing(6); self.sw = []
        cur = self.state['mood'].get('accent', 'none')
        for name, c in ACCENTS:
            s = Swatch(name, c, self.accent); s.on = (name == cur); h.addWidget(s); self.sw.append(s)
        h.addStretch(1)
        self.row(cv, 'Accent', 'Buttons, selections and focus rings across the apps. Moon red goes with the red hour.', None); cv.addWidget(w)
        cv = self.card(p, 'Glass')
        self.row(cv, 'Control Centre', 'Wi-Fi, Bluetooth, Night light, Creator Mode and the glass look on/off.', self.btn('Open', ['orez-control']))
        self.row(cv, 'Icon Studio', 'Glass icons for your apps.', self.btn('Open', ['orez-icons']))
        p.v.addStretch(1)
        return p

    def accent(self, name):
        for s in self.sw:
            s.on = (s.name == name); s.update()
        spawn(['orez-mood', 'accent', name])

    def page_clock(self):
        o = self.state['opts']
        p = self.page('Clock', 'The red hour: on the stroke of every hour the hour turns red, the moon rises red, and the bell rings.')
        cv = self.card(p, 'Time')
        self.row(cv, '24-hour clock', 'On the desktop clock and the Island (17:00 instead of 5:00 PM).', Switch(o.get('h24'), self.opt('h24')))
        self.row(cv, 'Seconds', 'Small seconds beside the minutes on the desktop clock.', Switch(o.get('seconds'), self.opt('seconds')))
        cv = self.card(p, 'Island')
        self.row(cv, 'Morning brief', 'Once a day the Island says good morning: the date, the weather (if on), and how long you played yesterday.', Switch(o.get('brief', True), self.opt('brief')))
        self.row(cv, 'Weather', 'On the desktop clock and in the brief. Uses the internet (wttr.in).', Switch(o.get('weather'), self.opt('weather')))
        p.v.addStretch(1)
        return p

    def page_wallpaper(self):
        st = self.state
        p = self.page('Wallpaper', 'Moving ink scenes and the Sleeping Under the Tree film. They pause by themselves behind full windows.')
        cv = self.card(p, 'Scene')
        g = QWidget(); gl = QGridLayout(g); gl.setContentsMargins(0, 10, 0, 10); gl.setSpacing(8)
        names = [('1', 'Sleeping Under the Tree'), ('2', 'Moon Tree'), ('3', 'Moon River'), ('4', 'Village, Night'), ('5', 'Ring at Dusk'), ('6', 'The film (2K)'), ('off', 'Still picture')]
        self.scn = Seg(names, st['scene'], lambda k: spawn(['orez-livewall', k]))
        for n, (k, _) in enumerate(names):
            gl.addWidget(self.scn.b[k], n // 4, n % 4)
        cv.addWidget(g)
        cv = self.card(p, 'The red moon')
        self.row(cv, 'Red moon every hour', 'The moon turns red with its light on everything for the first five minutes of each hour.',
                 Switch(st['redmoon'], lambda on: spawn(['orez-livewall', 'redmoon', 'on' if on else 'off'])))
        self.row(cv, 'See it now', 'Shows the red moon for 45 seconds.', self.btn('Red moon now', ['orez-livewall', 'red'], kind='red'))
        cv = self.card(p, 'Touch')
        self.row(cv, 'Depth and petals', 'The picture leans a little towards the mouse, and petals fly where you click on the desktop.',
                 Switch(st['touch'], lambda on: spawn(['orez-livewall', 'touch', 'on' if on else 'off'])))
        self.row(cv, 'Follow the time of day', 'A still ink painting that changes with the hours (dusk, day, village, night).', Switch(st['opts'].get('daywall'), self.opt('daywall')))
        p.v.addStretch(1)
        return p

    def page_sound(self):
        ch = self.state['chime']
        p = self.page('Sound', 'The hour bell rings on the stroke of every hour, never over a full-screen film or game.')
        cv = self.card(p, 'Hour bell')
        self.row(cv, 'Hour bell', None, Switch(ch.get('on', True), lambda on: spawn(['orez-chime', 'on' if on else 'off'])))
        self.row(cv, 'Sound', 'Temple bell, glass chime, or a singing bowl.',
                 Seg([('bell', 'Bell'), ('glass', 'Glass'), ('bowl', 'Bowl')], ch.get('sound', 'bell'), lambda k: (spawn(['orez-chime', 'sound', k]), QTimer.singleShot(250, lambda: spawn(['orez-chime', 'test', k])))))
        sl = QSlider(Qt.Horizontal); sl.setRange(10, 100); sl.setValue(int(ch.get('volume', 55))); sl.setFixedWidth(220)
        sl.sliderReleased.connect(lambda: (spawn(['orez-chime', 'volume', str(sl.value())]), QTimer.singleShot(300, lambda: spawn(['orez-chime', 'test']))))
        self.row(cv, 'Volume', None, sl)
        self.row(cv, 'Try it', None, self.btn('Ring now', ['orez-chime', 'test']))
        p.v.addStretch(1)
        return p

    def page_games(self):
        o = self.state['opts']
        p = self.page('Games', 'Game Mode gives a game the whole PC: full power, file indexing paused, sleep held off, notifications quiet, and other apps get a smaller share of the CPU and disk. It all comes back when you stop.')
        cv = self.card(p, 'Game Mode')
        self.row(cv, 'Start by itself', 'When a Steam, Proton, Wine, Lutris, Heroic or emulator game fills the screen for 3 seconds. Ends 10 seconds after the game closes.',
                 Switch(o.get('gameAuto', True), lambda on: spawn(['orez-game', 'auto', 'on' if on else 'off'])))
        self.row(cv, 'Game HUD', 'A small glass strip over the game: GPU load, temperature, time played. Meta+G hides or shows it.',
                 Switch(o.get('hud', True), lambda on: spawn(['orez-game', 'hud', 'on' if on else 'off'])))
        on = self.state['game'].get('on')
        self.row(cv, 'Game Mode now', 'For a game OREZ does not recognise.', self.btn('End Game Mode' if on else 'Start', ['orez-game', 'toggle'], kind='main'))
        cv = self.card(p, 'Your play time')
        hist = []
        try:
            for line in open(os.path.join(STATE, 'game-log.jsonl')):
                try:
                    hist.append(json.loads(line))
                except Exception:
                    pass
        except Exception:
            pass
        def fm(m):
            return '%d h %d min' % divmod(m, 60) if m >= 60 else '%d min' % m
        today = time.strftime('%Y-%m-%d'); wk = time.time() - 7 * 86400
        t = sum(e.get('minutes', 0) for e in hist if time.strftime('%Y-%m-%d', time.localtime(e['end'])) == today)
        w = sum(e.get('minutes', 0) for e in hist if e['end'] >= wk)
        self.row(cv, 'Today  ' + fm(t), 'This week  ' + fm(w), None)
        for e in reversed(hist[-5:]):
            self.row(cv, e.get('title') or 'Game', time.strftime('%a %-d %b, %H:%M', time.localtime(e['start'])) + '  ·  ' + fm(e.get('minutes', 0)), None)
        if not hist:
            self.row(cv, 'No games yet', 'Sessions appear here after Game Mode has been on.', None)
        p.v.addStretch(1)
        return p

    def page_focus(self):
        p = self.page('Focus', 'A quiet work session: the Island counts it down, notifications stay silent, and the bell rings once at the end.')
        cv = self.card(p, 'Start')
        self.row(cv, 'Focus', 'Meta+F starts 25 minutes.', self.pair(*[self.btn('%d min' % m, ['orez-focus', str(m)], kind='main' if m == 25 else None) for m in (25, 50, 90)]))
        self.row(cv, 'Stop', None, self.btn('End focus', ['orez-focus', 'stop']))
        cv = self.card(p, 'Quiet')
        live = js([sys.executable, '/usr/lib/orez/live.py', 'all'], {})
        self.row(cv, 'Do not disturb', 'Silence notifications until tomorrow morning.', Switch((live.get('toggles') or {}).get('dnd'), lambda on: spawn([sys.executable, '/usr/lib/orez/live.py', 'dnd', 'on' if on else 'off'])))
        p.v.addStretch(1)
        return p

    def page_signin(self):
        w = self.state['welcome']
        p = self.page('Sign-in', 'The OREZ login screen (night, the red hour, petals) and the welcome screen after it.')
        cv = self.card(p, 'Login screen')
        self.row(cv, 'OREZ login screen', 'Asks for your password to change it (it is a system setting).',
                 Switch(self.state['greeter'], lambda on: spawn(['pkexec', '/usr/bin/orez-greeter', 'on' if on else 'off'])))
        self.row(cv, 'Look at it', 'Opens the login screen in a window. Nothing is signed in.', self.btn('Preview', ['orez-greeter', 'test']))
        cv = self.card(p, 'Welcome screen')
        self.row(cv, 'Welcome screen', 'The red ring and your name while the desktop starts.', Switch(w.get('on', True), lambda on: spawn(['orez-hello', 'on' if on else 'off'])))
        self.row(cv, 'Welcome sound', 'A soft swell and a glass note as the ring closes.',
                 self.pair(self.btn('Play', ['orez-chime', 'welcome']), Switch(w.get('sound', True), lambda on: spawn(['orez-hello', 'sound', 'on' if on else 'off']))))
        ed = QLineEdit(w.get('name', '')); ed.setPlaceholderText('your first name'); ed.setFixedWidth(200)
        ed.editingFinished.connect(lambda: spawn(['orez-hello', 'name', ed.text().strip()]))
        self.row(cv, 'Your name', 'The welcome screen greets you with it. Empty: the name of your account.', ed)
        p.v.addStretch(1)
        return p

    def page_apps(self):
        p = self.page('Apps', 'OREZ in the apps you use most.')
        on = js(['orez-browser', 'status'], {}).get('on', False) if have('orez-browser') else False
        cv = self.card(p, 'YouTube and the browser')
        self.row(cv, 'OREZ Tube and OREZ Glass', 'YouTube in the OREZ look, and the black glass theme for Brave, Chrome, Chromium, Vivaldi, Edge and the YouTube web app. Close the browser fully and open it again after switching.',
                 Switch(on, lambda v: spawn(['orez-browser', 'setup' if v else 'undo'])))
        for k, what in [('Alt + K', 'Palette: search with filters, switch YouTube tabs, go to History, Watch later, Studio'), ('Alt + N', 'Notes pinned to the moment in the video; copy them as chapters'),
                        ('[  ]  \\', 'Speed in small steps (remembered per channel), back to 1×'), ('↑ past 100 %', 'Volume boost up to 300 %'), ('Alt + Z', 'Focus: no recommendations, comments or end cards'),
                        ('Alt + C', 'Cinema: the page goes dark around the video'), ('Alt + S', 'Save the frame as a picture'), ('Alt + L', 'Loop a part: A, then B, then off')]:
            l = QLabel(k); l.setStyleSheet('font-family:monospace;color:#ffffff;background:rgba(255,255,255,0.08);border-radius:8px;padding:4px 10px')
            self.row(cv, what, None, l)
        cv = self.card(p, 'On YouTube Studio')
        self.row(cv, 'Snippets', 'In a title or description box: a ✎ button inserts your saved lines (credits, links, hashtags), and turns your notes on that video into chapters.', None)
        cv = self.card(p, 'VideoStudio')
        self.row(cv, 'OREZ look', 'VideoStudio follows OREZ by itself (black and white glass, the red hour). Change it in VideoStudio: Settings, Look.', None)
        p.v.addStretch(1)
        return p

    def page_keys(self):
        p = self.page('Shortcuts', 'Meta is the Windows key.')
        cv = self.card(p)
        for k, what in [('Meta + ,', 'OREZ Studio'), ('Meta + F', 'Focus for 25 minutes'), ('Meta + G', 'Game HUD on or off'), ('Meta + Shift + G', 'Game Mode on or off'),
                        ('Meta + M', 'Mini window (picture in picture)'), ('Meta + Ctrl + Backspace', 'Rescue: puts the desktop right if something breaks'),
                        ('Click the Island', 'Open it: players, modes, timer'), ('Right-click the Island', 'Game Mode, Focus, notes, Studio')]:
            l = QLabel(k); l.setStyleSheet('font-family:monospace;color:#ffffff;background:rgba(255,255,255,0.08);border-radius:8px;padding:4px 10px')
            self.row(cv, what, None, l)
        p.v.addStretch(1)
        return p


def main():
    app = QApplication(sys.argv); app.setApplicationName('OREZ Studio'); app.setDesktopFileName('orez-studio')
    a = sys.argv[1:]
    if '--snapshot' in a:
        d = a[a.index('--snapshot') + 1]; os.makedirs(d, exist_ok=True)
        w = Studio(); w.show(); app.processEvents()
        for key, _ in PAGES:
            w.go(key); app.processEvents(); w.grab().save(os.path.join(d, 'studio_%s.png' % key))
        return 0
    w = Studio(a[0] if a else 'look'); w.show(); w.raise_(); w.activateWindow()
    return app.exec()


if __name__ == '__main__':
    sys.exit(main())
