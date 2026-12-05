#!/usr/bin/env python3
"""OREZ Control Centre: quick toggles in one panel. Runs as the user; every tile runs one ordinary command."""
import os, sys, shutil, subprocess, time
from PySide6.QtCore import Qt, QTimer
from PySide6.QtGui import QFont
from PySide6.QtWidgets import QApplication, QWidget, QGridLayout, QVBoxLayout, QPushButton, QLabel, QSlider, QHBoxLayout

STATE = os.path.join(os.environ.get('XDG_STATE_HOME', os.path.expanduser('~/.local/state')), 'orez'); os.makedirs(STATE, exist_ok=True)
CREATOR = os.path.join(STATE, 'creator-mode.pid')
def have(c): return shutil.which(c) is not None
def out(cmd):
    try: return subprocess.run(cmd, capture_output=True, text=True, timeout=4).stdout.strip()
    except Exception: return ''
def run(cmd):
    try: subprocess.run(cmd, capture_output=True, timeout=6)
    except Exception: pass
def spawn(cmd): subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)

def wifi_get(): return None if not have('nmcli') else out(['nmcli', 'radio', 'wifi']) == 'enabled'
def wifi_set(on): run(['nmcli', 'radio', 'wifi', 'on' if on else 'off'])
def bt_get(): return None if not have('bluetoothctl') else 'Powered: yes' in out(['bluetoothctl', 'show'])
def bt_set(on): run(['bluetoothctl', 'power', 'on' if on else 'off'])
def night_get(): return None if not have('kreadconfig6') else out(['kreadconfig6', '--file', 'kwinrc', '--group', 'NightColor', '--key', 'Active']) == 'true'
def night_set(on):
    run(['kwriteconfig6', '--file', 'kwinrc', '--group', 'NightColor', '--key', 'Active', 'true' if on else 'false'])
    if on: run(['kwriteconfig6', '--file', 'kwinrc', '--group', 'NightColor', '--key', 'Mode', 'Constant'])
    for q in ('qdbus6', 'qdbus'):
        if have(q): run([q, 'org.kde.KWin', '/KWin', 'reconfigure']); break
def creator_get():
    try: os.kill(int(open(CREATOR).read()), 0); return True
    except Exception: return False
def creator_set(on):
    if on:
        if have('powerprofilesctl'): run(['powerprofilesctl', 'set', 'performance'])
        if have('balooctl6'): run(['balooctl6', 'suspend'])
        if have('systemd-inhibit'):
            p = subprocess.Popen(['systemd-inhibit', '--what=sleep:idle', '--who=OREZ Creator Mode', '--why=Rendering', 'sleep', 'infinity'], start_new_session=True)
            open(CREATOR, 'w').write(str(p.pid))
    else:
        try: os.kill(int(open(CREATOR).read()), 15)
        except Exception: pass
        try: os.remove(CREATOR)
        except Exception: pass
        if have('powerprofilesctl'): run(['powerprofilesctl', 'set', 'balanced'])
        if have('balooctl6'): run(['balooctl6', 'resume'])
def game_get(): return os.path.exists(os.path.join(STATE, 'game.json')) if have('orez-game') else None
def game_set(on): run(['orez-game', 'on' if on else 'off'])
def look_get():
    if not have('plasma-apply-colorscheme') or not have('kreadconfig6'): return None
    return out(['kreadconfig6', '--file', 'kdeglobals', '--group', 'General', '--key', 'ColorScheme']) == 'OREZMono'
def look_set(on):
    """Glass look on: mono colours, glass panels, glass icons. Off: the classic dark look and the icons used before."""
    schemes = out(['plasma-apply-colorscheme', '--list-schemes'])
    if on:
        run(['plasma-apply-colorscheme', 'OREZMono' if 'OREZMono' in schemes else 'BreezeDark'])
        if have('plasma-apply-desktoptheme'): run(['plasma-apply-desktoptheme', 'OREZ-Glass' if os.path.isdir('/usr/share/plasma/desktoptheme/OREZ-Glass') else 'breeze-dark'])
        if have('orez-icons'): spawn(['orez-icons', '--apply'])
    else:
        run(['plasma-apply-colorscheme', 'OREZInk' if 'OREZInk' in schemes else 'BreezeDark'])
        if have('plasma-apply-desktoptheme'): run(['plasma-apply-desktoptheme', 'breeze-dark'])
        if have('orez-icons'): spawn(['orez-icons', '--classic'])
def vol_get():
    s = out(['wpctl', 'get-volume', '@DEFAULT_AUDIO_SINK@']) if have('wpctl') else ''
    try: return int(float(s.split()[1]) * 100)
    except Exception: return None
def vol_set(v): run(['wpctl', 'set-volume', '-l', '1.0', '@DEFAULT_AUDIO_SINK@', f'{v}%'])

TOGGLES = [('Wi-Fi', wifi_get, wifi_set), ('Bluetooth', bt_get, bt_set), ('Night light', night_get, night_set), ('Creator Mode', creator_get, creator_set), ('Game Mode', game_get, game_set), ('Glass look', look_get, look_set)]
ACTIONS = [('OREZ Studio\nmoods, colours, sounds', ['orez-studio']), ('Focus 25 min\nquiet, Island counts down', ['orez-focus', '25']), ('Screenshot', ['orez-screenshot', 'full']), ('System status', ['orez-pulse', '--show']), ('Float video\nfrom a copied YouTube link', ['orez-float']), ('Claude side by side\n2 chat windows', ['orez-claude', '2']), ('Scene: Create\nBlender + VideoStudio', ['orez-scene', 'create']), ('Scene: Story\nBrave + Claude', ['orez-scene', 'story']), ('Scene: Play\nSteam', ['orez-scene', 'play']), ('New glass folder\non the desktop', ['orez-folder', 'new']), ('Live wallpaper\n5 moving scenes', ['orez-livewall']), ('Icon Studio', ['orez-icons']), ('Restore my bar', ['orez-dock', 'restore']), ('Clean broken dock icons', ['orez-dock', 'clean']), ('Check for update', ['orez-install-update']), ('Rescue', ['orez-rescue']), ('Settings', ['systemsettings'])]
CSS = """
QWidget#root{background:#0c0c0d;border:1px solid #3a3a3c;border-radius:18px}
QLabel{color:#f2f2f2} QLabel#sub{color:#8c8c8c;font-size:11px}
QPushButton{background:#18181a;color:#d6d6d6;border:1px solid #303032;border-radius:14px;padding:9px 10px;font-size:12px;text-align:left}
QPushButton:hover{background:#242426}
QPushButton[on="true"]{background:#ededed;border-color:#ffffff;color:#0a0a0a}
QPushButton[na="true"]{color:#5e5e5e}
QSlider::groove:horizontal{height:8px;background:#242426;border-radius:4px}
QSlider::sub-page:horizontal{background:#f2f2f2;border-radius:4px}
QSlider::handle:horizontal{width:18px;margin:-6px 0;border-radius:9px;background:#f2f2f2}
"""
class Centre(QWidget):
    def __init__(self):
        super().__init__(None, Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint); self.setAttribute(Qt.WA_TranslucentBackground)
        root = QWidget(self); root.setObjectName('root'); lay0 = QVBoxLayout(self); lay0.setContentsMargins(0, 0, 0, 0); lay0.addWidget(root)
        v = QVBoxLayout(root); v.setContentsMargins(20, 18, 20, 20); v.setSpacing(12)
        t = QLabel('OREZ Control Centre'); f = QFont(); f.setPointSize(13); f.setBold(True); t.setFont(f); v.addWidget(t)
        g = QGridLayout(); g.setSpacing(10); self.btns = []
        for i, (name, getter, setter) in enumerate(TOGGLES):
            b = QPushButton(name); b.clicked.connect(lambda _=False, i=i: self.toggle(i)); g.addWidget(b, i // 2, i % 2); self.btns.append(b)
        for j, (name, cmd) in enumerate(ACTIONS):
            b = QPushButton(name); b.clicked.connect(lambda _=False, c=cmd: (spawn(c), self.hide())); g.addWidget(b, (len(TOGGLES) + 1) // 2 + j // 2, j % 2)
            if not have(cmd[0]): b.setProperty('na', True); b.setEnabled(False)
        v.addLayout(g)
        h = QHBoxLayout(); self.vl = QLabel('Volume'); h.addWidget(self.vl); self.sl = QSlider(Qt.Horizontal); self.sl.setRange(0, 100); self.sl.valueChanged.connect(self.vol); h.addWidget(self.sl, 1); v.addLayout(h)
        cb = QPushButton('Close'); cb.clicked.connect(lambda: (self.hide(), QApplication.quit())); v.addWidget(cb)
        s = QLabel('Meta+Comma: OREZ Studio.  Meta+F: focus.  Meta+Shift+G: Game Mode.  Meta+M: mini window.  Meta+Ctrl+Backspace: Rescue.'); s.setObjectName('sub'); s.setWordWrap(True); v.addWidget(s)
        self.setStyleSheet(CSS); self.resize(420, 990); self.refresh()
    def refresh(self):
        for b, (name, getter, _) in zip(self.btns, TOGGLES):
            st = getter(); b.setProperty('on', bool(st)); b.setProperty('na', st is None); b.setEnabled(st is not None)
            b.setText(f"{name}\n{'unavailable' if st is None else 'On' if st else 'Off'}"); b.style().unpolish(b); b.style().polish(b)
        vv = vol_get(); self.sl.blockSignals(True); self.sl.setEnabled(vv is not None); self.sl.setValue(vv or 0); self.sl.blockSignals(False); self.vl.setText(f"Volume  {vv if vv is not None else '–'}")
    def toggle(self, i):
        name, getter, setter = TOGGLES[i]; setter(not getter()); QTimer.singleShot(900, self.refresh)
    def vol(self, v): vol_set(v); self.vl.setText(f'Volume  {v}')
    def keyPressEvent(self, e):
        if e.key() == Qt.Key_Escape: self.hide(); QApplication.quit()

def main():
    app = QApplication(sys.argv); app.setApplicationName('OREZ Control Centre'); app.setDesktopFileName('orez-control'); w = Centre()
    if '--snapshot' in sys.argv: w.grab().save(sys.argv[sys.argv.index('--snapshot') + 1]); return 0
    w.show(); w.raise_(); w.activateWindow(); return app.exec()
if __name__ == '__main__': sys.exit(main())
