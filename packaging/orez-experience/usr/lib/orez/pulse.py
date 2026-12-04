#!/usr/bin/env python3
"""OREZ Pulse: live CPU / GPU / memory / temperature / fan / power readout in the system tray.
Polls only while its window is open. No root, no network."""
import os, sys, glob, subprocess, shutil, time
from PySide6.QtCore import Qt, QTimer, QRectF
from PySide6.QtGui import QColor, QPainter, QFont, QIcon, QPixmap, QAction
from PySide6.QtWidgets import QApplication, QWidget, QSystemTrayIcon, QMenu

AUTOSTART = os.path.join(os.environ.get('XDG_CONFIG_HOME', os.path.expanduser('~/.config')), 'autostart', 'orez-pulse.desktop')
CPU_TDP_W = 76.0   # Ryzen 5 5600 package power limit (PPT); CPU watts are an estimate from load
BASE_W = 38.0      # board, RAM, drives, fans, PSU loss at idle: estimate

def colour(frac):
    if frac >= 0.85: return QColor('#ff6b6b')
    if frac >= 0.65: return QColor('#e8c27a')
    return QColor('#f2f2f2')

class Sampler:
    def __init__(self):
        self.prev = None
        self.k10 = next((os.path.dirname(p) for p in glob.glob('/sys/class/hwmon/hwmon*/name') if open(p).read().strip() == 'k10temp'), None)
        self.smi = shutil.which('nvidia-smi')
        self.fans = [p for p in glob.glob('/sys/class/hwmon/hwmon*/fan*_input')]
    def cpu(self):
        v = list(map(int, open('/proc/stat').readline().split()[1:8])); idle = v[3] + v[4]; tot = sum(v)
        if self.prev is None: self.prev = (idle, tot); return 0.0
        di, dt = idle - self.prev[0], tot - self.prev[1]; self.prev = (idle, tot)
        return 0.0 if dt <= 0 else max(0.0, min(1.0, 1 - di / dt))
    def mem(self):
        d = {}
        for line in open('/proc/meminfo'):
            k, v = line.split(':'); d[k] = int(v.split()[0])
        tot = d['MemTotal']; used = tot - d.get('MemAvailable', 0)
        return used / 1048576, tot / 1048576
    def cpu_temp(self):
        try: return int(open(self.k10 + '/temp1_input').read()) / 1000
        except Exception: return None
    def cpu_fan(self):
        vals = []
        for p in self.fans:
            try:
                v = int(open(p).read())
                if v > 0: vals.append(v)
            except Exception: pass
        return max(vals) if vals else None
    def gpu(self):
        if not self.smi: return None
        try:
            out = subprocess.run([self.smi, '--query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu,power.draw,fan.speed', '--format=csv,noheader,nounits'], capture_output=True, text=True, timeout=3).stdout.strip().splitlines()[0]
            u, mu, mt, t, p, f = [x.strip() for x in out.split(',')]
            num = lambda s: float(s) if s.replace('.', '', 1).isdigit() else None
            return dict(usage=num(u), vram=num(mu), vram_total=num(mt), temp=num(t), power=num(p), fan=num(f))
        except Exception: return None
    def sample(self):
        c = self.cpu(); used, tot = self.mem(); g = self.gpu() or {}
        rows = [('CPU', c, f'{c*100:.0f} %')]
        rows.append(('GPU', (g.get('usage') or 0) / 100, f"{g['usage']:.0f} %" if g.get('usage') is not None else 'no data'))
        rows.append(('Memory', used / tot, f'{used:.1f} / {tot:.0f} GB'))
        if g.get('vram_total'): rows.append(('GPU memory', g['vram'] / g['vram_total'], f"{g['vram']/1024:.1f} / {g['vram_total']/1024:.0f} GB"))
        ct = self.cpu_temp(); gt = g.get('temp')
        rows.append(('CPU temp', (ct or 0) / 95, f'{ct:.0f} °C' if ct is not None else 'no data'))
        rows.append(('GPU temp', (gt or 0) / 87, f'{gt:.0f} °C' if gt is not None else 'no data'))
        cf = self.cpu_fan(); gf = g.get('fan')
        fan_txt = f"CPU {cf} rpm" if cf else 'CPU: no sensor'
        fan_txt += f"  ·  GPU {gf:.0f} %" if gf is not None else '  ·  GPU: no data'
        rows.append(('Fans', (gf or 0) / 100, fan_txt))
        gp = g.get('power') or 0; cp = 9 + c * (CPU_TDP_W - 9); total = gp + cp + BASE_W
        rows.append(('Power', total / 260, f'≈ {total:.0f} W   (GPU {gp:.0f} W real, rest estimated)'))
        return rows

class Panel(QWidget):
    def __init__(self, sampler):
        super().__init__(None, Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint)
        self.setAttribute(Qt.WA_TranslucentBackground); self.s = sampler; self.rows = sampler.sample()
        self.resize(400, 62 + 46 * len(self.rows)); self.timer = QTimer(self); self.timer.timeout.connect(self.tick)
    def tick(self): self.rows = self.s.sample(); self.resize(400, 62 + 46 * len(self.rows)); self.update()
    def showEvent(self, e): self.tick(); self.timer.start(1500)
    def hideEvent(self, e): self.timer.stop()
    def focusOutEvent(self, e): self.hide()
    def keyPressEvent(self, e):
        if e.key() == Qt.Key_Escape: self.hide()
    def paintEvent(self, e):
        p = QPainter(self); p.setRenderHint(QPainter.Antialiasing)
        p.setBrush(QColor(12, 12, 13, 240)); p.setPen(QColor(255, 255, 255, 70)); p.drawRoundedRect(QRectF(0.5, 0.5, self.width() - 1, self.height() - 1), 18, 18)
        f = QFont(); f.setPointSize(12); f.setBold(True); p.setFont(f); p.setPen(QColor('#f2f2f2')); p.drawText(22, 34, 'OREZ Pulse')
        f.setPointSize(8); f.setBold(False); p.setFont(f); p.setPen(QColor('#8c8c8c')); p.drawText(QRectF(0, 18, self.width() - 22, 20), Qt.AlignRight, 'live · updates while open')
        y = 54
        for name, frac, text in self.rows:
            frac = max(0.0, min(1.0, frac))
            f.setPointSize(9); f.setBold(True); p.setFont(f); p.setPen(QColor('#d6d6d6')); p.drawText(22, y + 12, name)
            f.setBold(False); p.setFont(f); p.setPen(QColor('#f2f2f2')); p.drawText(QRectF(110, y, self.width() - 132, 16), Qt.AlignRight, text)
            bar = QRectF(22, y + 22, self.width() - 44, 8); p.setPen(Qt.NoPen); p.setBrush(QColor(255, 255, 255, 26)); p.drawRoundedRect(bar, 4, 4)
            p.setBrush(colour(frac)); p.drawRoundedRect(QRectF(bar.x(), bar.y(), max(8, bar.width() * frac), 8), 4, 4)
            y += 46

def tray_icon():
    pm = QPixmap(64, 64); pm.fill(Qt.transparent); p = QPainter(pm); p.setRenderHint(QPainter.Antialiasing); p.setPen(Qt.NoPen)
    for i, (h, c) in enumerate(((30, '#3ddc97'), (46, '#e8c27a'), (22, '#5aa9ff'))):
        p.setBrush(QColor(c)); p.drawRoundedRect(QRectF(8 + i * 18, 56 - h, 12, h), 4, 4)
    p.end(); return QIcon(pm)

def set_autostart(on):
    if on:
        os.makedirs(os.path.dirname(AUTOSTART), exist_ok=True)
        open(AUTOSTART, 'w').write('[Desktop Entry]\nType=Application\nName=OREZ Pulse\nExec=orez-pulse\nIcon=utilities-system-monitor\nX-KDE-autostart-phase=2\n')
    elif os.path.exists(AUTOSTART): os.remove(AUTOSTART)

def main():
    app = QApplication(sys.argv); app.setQuitOnLastWindowClosed(False); app.setApplicationName('OREZ Pulse'); app.setDesktopFileName('orez-pulse')
    s = Sampler(); panel = Panel(s)
    if '--snapshot' in sys.argv:
        time.sleep(0.4); panel.rows = s.sample(); panel.resize(400, 62 + 46 * len(panel.rows)); panel.grab().save(sys.argv[sys.argv.index('--snapshot') + 1]); return 0
    # one Pulse only: a second start just asks the running one to show its window, then leaves.
    # Plain Unix socket from Python's own library (PySide6.QtNetwork is not installed on OREZ).
    import socket
    from PySide6.QtCore import QSocketNotifier
    path = os.path.join(os.environ.get('XDG_RUNTIME_DIR', '/tmp'), 'orez-pulse-%d.sock' % os.getuid())
    try:
        c = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); c.settimeout(0.4); c.connect(path)
        c.sendall(b'show' if '--show' in sys.argv else b'ping'); c.close(); return 0
    except OSError:
        pass
    try: os.unlink(path)
    except OSError: pass
    server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    try:
        server.bind(path); server.listen(4); server.setblocking(False)
    except OSError:
        server = None
    tray = QSystemTrayIcon(tray_icon()); tray.setToolTip('OREZ Pulse: click for live system status')
    menu = QMenu(); a_open = QAction('Show status'); a_auto = QAction('Start with OREZ'); a_auto.setCheckable(True); a_auto.setChecked(os.path.exists(AUTOSTART)); a_quit = QAction('Quit OREZ Pulse')
    toggle = lambda *_: (panel.hide() if panel.isVisible() else (panel.show(), panel.raise_(), panel.activateWindow()))
    a_open.triggered.connect(toggle); a_auto.toggled.connect(set_autostart); a_quit.triggered.connect(app.quit)
    for a in (a_open, a_auto, a_quit): menu.addAction(a)
    tray.setContextMenu(menu); tray.activated.connect(lambda r: toggle() if r == QSystemTrayIcon.Trigger else None); tray.show()
    def incoming(*_):
        try:
            conn, _addr = server.accept(); conn.settimeout(0.3); msg = conn.recv(16); conn.close()
        except OSError:
            return
        if msg.startswith(b'show') and not panel.isVisible(): toggle()
    if server is not None:
        notifier = QSocketNotifier(server.fileno(), QSocketNotifier.Read); notifier.activated.connect(incoming)
    if '--show' in sys.argv: toggle()
    return app.exec()

if __name__ == '__main__': sys.exit(main())
