#!/usr/bin/env python3
"""OREZ Icon Studio: turns the icon of every installed app into a black-and-white glass tile.

Nothing is drawn from memory: each tile is made on this PC from the icon the app itself installed.
The result is a normal icon theme in ~/.local/share/icons/OREZ-Glass, so "Classic" brings the old icons back.

  orez-icons                 open Icon Studio (preview, shape, apply, classic)
  orez-icons --apply         build the theme with the saved shape and switch to it
  orez-icons --classic       switch back to the normal icons
  orez-icons --build DIR     only build into DIR (used for tests)
"""
import configparser, glob, json, os, shutil, subprocess, sys

from PySide6.QtCore import QPointF, QRectF, QSize, Qt
from PySide6.QtGui import (QColor, QIcon, QImage, QLinearGradient, QPainter, QPainterPath, QPen, QPixmap)

HOME = os.path.expanduser('~')
DATA = os.environ.get('XDG_DATA_HOME', os.path.join(HOME, '.local/share'))
CONF = os.path.join(os.environ.get('XDG_CONFIG_HOME', os.path.join(HOME, '.config')), 'orez')
THEME_DIR = os.path.join(DATA, 'icons', 'OREZ-Glass')
BASE_THEME = 'breeze-dark'
APP_DIRS = [os.path.join(DATA, 'applications'), '/usr/local/share/applications', '/usr/share/applications',
            '/var/lib/flatpak/exports/share/applications', os.path.join(DATA, 'flatpak/exports/share/applications'),
            '/var/lib/snapd/desktop/applications', os.path.join(HOME, 'Desktop')]
ICON_DIRS = [os.path.join(DATA, 'icons'), os.path.join(HOME, '.icons'), '/usr/local/share/icons', '/usr/share/icons',
             '/var/lib/flatpak/exports/share/icons', os.path.join(DATA, 'flatpak/exports/share/icons'),
             '/var/lib/snapd/desktop/icons', '/usr/share/pixmaps']
S = 256
SHAPES = ('squircle', 'circle', 'rounded')


def settings():
    try:
        return json.load(open(os.path.join(CONF, 'icons.json')))
    except Exception:
        return {'shape': 'squircle', 'glyph': 'color'}


def save_settings(s):
    os.makedirs(CONF, exist_ok=True)
    json.dump(s, open(os.path.join(CONF, 'icons.json'), 'w'))


def app_entries():
    """[(desktop file, icon name or path, app name)] for every launcher the user can see."""
    out, seen = [], set()
    for d in APP_DIRS:
        for f in sorted(glob.glob(os.path.join(d, '*.desktop'))):
            key = os.path.basename(f) if d != os.path.join(HOME, 'Desktop') else f
            if key in seen:
                continue          # a user copy hides the system file of the same name
            cp = configparser.RawConfigParser(strict=False)
            cp.optionxform = str
            try:
                cp.read(f, encoding='utf-8')
                e = cp['Desktop Entry']
            except Exception:
                continue
            seen.add(key)
            if e.get('Type', 'Application') != 'Application' or e.get('Hidden', 'false').lower() == 'true':
                continue
            out.append((f, e.get('X-OREZ-OldIcon', e.get('Icon', '')).strip(), e.get('Name', os.path.basename(f)[:-8])))
    return out


def app_icons():
    found = {}
    for f, ic, name in app_entries():
        if ic and ic not in found:
            found[ic] = name
    return found


def slug(path_or_name):
    import hashlib, re
    base = re.sub(r'[^A-Za-z0-9_.-]+', '-', os.path.splitext(os.path.basename(path_or_name))[0]).strip('-') or 'app'
    return 'orez-forced-%s-%s' % (base[:40], hashlib.sha1(path_or_name.encode()).hexdigest()[:8])


def set_icon_line(text, icon, keep_old=None):
    """Rewrites Icon= inside [Desktop Entry] only; remembers the old value once in X-OREZ-OldIcon."""
    lines, out, inside, done, has_old = text.splitlines(), [], False, False, 'X-OREZ-OldIcon=' in text
    for ln in lines:
        if ln.startswith('['):
            if inside and not done:
                out.append('Icon=' + icon); done = True
            inside = ln.strip() == '[Desktop Entry]'
        if inside and ln.startswith('Icon='):
            if keep_old is not None and not has_old:
                out.append('X-OREZ-OldIcon=' + keep_old)
            out.append('Icon=' + icon); done = True
            continue
        out.append(ln)
    if inside and not done:
        if keep_old is not None and not has_old:
            out.append('X-OREZ-OldIcon=' + keep_old)
        out.append('Icon=' + icon)
    return '\n'.join(out) + '\n'


def force_launcher(desktop_file, old_icon, new_icon):
    """Points one launcher at its glass icon. User files are edited in place (old value kept inside the file);
    system files get a user copy of the same name, marked X-OREZ-Shadow, which hides the system one."""
    try:
        text = open(desktop_file, encoding='utf-8', errors='replace').read()
    except Exception:
        return False
    user_apps = os.path.join(DATA, 'applications')
    try:
        if os.access(desktop_file, os.W_OK) and (desktop_file.startswith(HOME + os.sep)):
            mode = os.stat(desktop_file).st_mode
            open(desktop_file, 'w', encoding='utf-8').write(set_icon_line(text, new_icon, old_icon))
            os.chmod(desktop_file, mode)
        else:
            os.makedirs(user_apps, exist_ok=True)
            dest = os.path.join(user_apps, os.path.basename(desktop_file))
            if os.path.exists(dest):
                return False
            body = set_icon_line(text, new_icon, old_icon)
            body = body.replace('[Desktop Entry]\n', '[Desktop Entry]\nX-OREZ-Shadow=true\n', 1)
            open(dest, 'w', encoding='utf-8').write(body)
        return True
    except Exception:
        return False


def unforce_all():
    """Classic: undo every forced launcher."""
    n = 0
    for d in (os.path.join(DATA, 'applications'), os.path.join(HOME, 'Desktop')):
        for f in glob.glob(os.path.join(d, '*.desktop')):
            try:
                text = open(f, encoding='utf-8', errors='replace').read()
            except Exception:
                continue
            if 'X-OREZ-Shadow=true' in text:
                os.remove(f); n += 1
            elif 'X-OREZ-OldIcon=' in text:
                old = [l for l in text.splitlines() if l.startswith('X-OREZ-OldIcon=')][0].split('=', 1)[1]
                keep = [l for l in text.splitlines() if not l.startswith('X-OREZ-OldIcon=')]
                keep = [('Icon=' + old) if l.startswith('Icon=orez-forced-') else l for l in keep]
                if not old:
                    keep = [l for l in keep if l != 'Icon=']
                mode = os.stat(f).st_mode
                open(f, 'w', encoding='utf-8').write('\n'.join(keep) + '\n'); os.chmod(f, mode); n += 1
    return n


def letter_source(label):
    """For an app with no icon at all: its first letter, so it still gets a tile."""
    from PySide6.QtGui import QFont
    img = QImage(S, S, QImage.Format_ARGB32); img.fill(Qt.transparent)
    q = QPainter(img); q.setRenderHint(QPainter.Antialiasing)
    f = QFont(); f.setPixelSize(int(S * 0.78)); f.setWeight(QFont.DemiBold); q.setFont(f); q.setPen(QColor(255, 255, 255))
    q.drawText(QRectF(0, 0, S, S), Qt.AlignCenter, (label.strip()[:1] or '?').upper()); q.end()
    return img


def shape_path(shape, r):
    p = QPainterPath()
    if shape == 'circle':
        p.addEllipse(r)
    elif shape == 'rounded':
        p.addRoundedRect(r, r.width() * 0.16, r.height() * 0.16)
    else:  # squircle: superellipse
        import math
        cx, cy, a = r.center().x(), r.center().y(), r.width() / 2
        n = 4.6
        for i in range(0, 361, 3):
            t = math.radians(i)
            c, s = math.cos(t), math.sin(t)
            x = cx + a * (abs(c) ** (2 / n)) * (1 if c >= 0 else -1)
            y = cy + a * (abs(s) ** (2 / n)) * (1 if s >= 0 else -1)
            p.moveTo(x, y) if i == 0 else p.lineTo(x, y)
        p.closeSubpath()
    return p


def load_source(name):
    """The app's own icon as a square ARGB image, or None."""
    pm = QPixmap()
    if os.path.isabs(name):
        if os.path.exists(name):
            pm = QIcon(name).pixmap(QSize(S, S))
    else:
        ic = QIcon.fromTheme(name)
        if not ic.isNull():
            pm = ic.pixmap(QSize(S, S))
        if pm.isNull():
            for ext in ('.svg', '.png', '.xpm'):
                p = os.path.join('/usr/share/pixmaps', name + ext)
                if os.path.exists(p):
                    pm = QIcon(p).pixmap(QSize(S, S)); break
    if pm.isNull():
        return None
    img = QImage(S, S, QImage.Format_ARGB32_Premultiplied)
    img.fill(Qt.transparent)
    q = QPainter(img)
    q.setRenderHint(QPainter.SmoothPixmapTransform)
    sc = pm.scaled(S, S, Qt.KeepAspectRatio, Qt.SmoothTransformation)
    q.drawPixmap((S - sc.width()) // 2, (S - sc.height()) // 2, sc)
    q.end()
    return img.convertToFormat(QImage.Format_ARGB32)


def glyph_from(img, style):
    """White glyph from the app icon. Flat tiles keep only what stands out from their background."""
    w, h = img.width(), img.height()
    px = [[img.pixelColor(x, y) for x in range(0, w, 1)] for y in range(0, h, 1)]
    lum = lambda c: (0.299 * c.red() + 0.587 * c.green() + 0.114 * c.blue()) / 255.0
    xs = [x for y in range(0, h, 4) for x in range(0, w, 4) if px[y][x].alpha() > 40]
    ys = [y for y in range(0, h, 4) for x in range(0, w, 4) if px[y][x].alpha() > 40]
    if not xs:
        return None
    x0, x1, y0, y1 = min(xs), max(xs) + 4, min(ys), max(ys) + 4
    box = max(1, (x1 - x0) * (y1 - y0) / 16)
    cover = len(xs) / box
    # background colour of a tile-like icon: the most common opaque colour around its rim
    ring = []
    for i in range(8, 100, 4):
        t = i / 100.0
        for (fx, fy) in ((t, 0.12), (t, 0.88), (0.12, t), (0.88, t)):
            c = px[min(h - 1, int(y0 + fy * (y1 - y0)))][min(w - 1, int(x0 + fx * (x1 - x0)))]
            if c.alpha() > 200:
                ring.append(lum(c))
    tile = cover > 0.80 and len(ring) > 40
    ring.sort()
    bg = ring[len(ring) // 2] if ring else 0.0
    spread = (ring[int(len(ring) * 0.9)] - ring[int(len(ring) * 0.1)]) if len(ring) > 10 else 1.0
    tile = tile and spread < 0.22
    out = QImage(w, h, QImage.Format_ARGB32)
    out.fill(Qt.transparent)
    kept = 0
    for y in range(h):
        row = px[y]
        for x in range(w):
            c = row[x]
            a = c.alpha() / 255.0
            if a < 0.02:
                continue
            l = lum(c)
            if tile:
                k = min(1.0, abs(l - bg) * 2.6)
                k = 0.0 if k < 0.12 else k
            else:
                k = 0.42 + 0.58 * l
            if style == 'grey' and not tile:
                g = int(255 * (0.25 + 0.75 * l)); col = QColor(g, g, g, int(255 * a))
            else:
                col = QColor(255, 255, 255, int(255 * a * k))
            if col.alpha() > 8:
                kept += 1
                out.setPixelColor(x, y, col)
    if tile and kept < w * h * 0.015:   # nothing stood out: fall back to a shaded copy
        return glyph_from_shaded(px, w, h, lum)
    return out, (tile)


def glyph_from_shaded(px, w, h, lum):
    out = QImage(w, h, QImage.Format_ARGB32); out.fill(Qt.transparent)
    for y in range(h):
        for x in range(w):
            c = px[y][x]
            if c.alpha() > 5:
                out.setPixelColor(x, y, QColor(255, 255, 255, int(c.alpha() * (0.30 + 0.70 * lum(c)))))
    return out, False


def crop_to_content(img):
    w, h = img.width(), img.height()
    xs, ys = [], []
    for y in range(0, h, 2):
        for x in range(0, w, 2):
            if img.pixelColor(x, y).alpha() > 24:
                xs.append(x); ys.append(y)
    if not xs:
        return img
    return img.copy(min(xs), min(ys), max(xs) - min(xs) + 2, max(ys) - min(ys) + 2)


def is_full_tile(img):
    """True when the app's own icon already fills a square or round plate (so it should fill our tile, not sit on it)."""
    small = img.scaled(48, 48, Qt.IgnoreAspectRatio, Qt.SmoothTransformation)
    solid = sum(1 for y in range(48) for x in range(48) if small.pixelColor(x, y).alpha() > 200)
    edge = sum(1 for i in range(6, 42) for (x, y) in ((i, 5), (i, 42), (5, i), (42, i)) if small.pixelColor(x, y).alpha() > 200)
    return solid > 48 * 48 * 0.70 and edge > 4 * 36 * 0.80


def make_tile(name, shape='squircle', style='color', label=None):
    src = load_source(name) if name else None
    lettered = False
    if src is None:
        if label is None:
            return None
        src = letter_source(label); lettered = True
    colour = (style == 'color') and not lettered
    full = colour and is_full_tile(src)
    if colour:
        glyph = crop_to_content(src)
    else:
        g = glyph_from(src.scaled(128, 128, Qt.IgnoreAspectRatio, Qt.SmoothTransformation), 'white' if lettered else style)
        if g is None:
            return None
        glyph = crop_to_content(g[0])
    img = QImage(S, S, QImage.Format_ARGB32_Premultiplied)
    img.fill(Qt.transparent)
    p = QPainter(img)
    p.setRenderHints(QPainter.Antialiasing | QPainter.SmoothPixmapTransform)
    r = QRectF(10, 10, S - 20, S - 20)
    path = shape_path(shape, r)
    body = QLinearGradient(0, r.top(), 0, r.bottom())
    body.setColorAt(0, QColor(46, 46, 49, 238)); body.setColorAt(0.5, QColor(22, 22, 24, 240)); body.setColorAt(1, QColor(8, 8, 9, 244))
    p.fillPath(path, body)
    p.save(); p.setClipPath(path)
    if full:   # the app's own plate becomes the tile, in its own colours
        k = max(r.width() / glyph.width(), r.height() / glyph.height())
        gw, gh = glyph.width() * k, glyph.height() * k
        p.drawImage(QRectF(r.center().x() - gw / 2, r.center().y() - gh / 2, gw, gh), glyph)
    sheen = QLinearGradient(r.left(), r.top(), r.right(), r.bottom())
    sheen.setColorAt(0.0, QColor(255, 255, 255, 34)); sheen.setColorAt(0.42, QColor(255, 255, 255, 5)); sheen.setColorAt(1.0, QColor(255, 255, 255, 0))
    p.fillRect(r, sheen)
    sw = QPainterPath()   # the light sweep in the lower right corner, as in the reference picture
    sw.moveTo(r.right(), r.top() + r.height() * 0.50)
    sw.cubicTo(r.right() - r.width() * 0.22, r.top() + r.height() * 0.78, r.left() + r.width() * 0.52, r.bottom() - r.height() * 0.06, r.left() + r.width() * 0.30, r.bottom())
    sw.lineTo(r.right(), r.bottom()); sw.closeSubpath()
    sg = QLinearGradient(r.left() + r.width() * 0.3, r.bottom(), r.right(), r.top() + r.height() * 0.5)
    sg.setColorAt(0, QColor(255, 255, 255, 0)); sg.setColorAt(0.75, QColor(255, 255, 255, 26)); sg.setColorAt(1, QColor(255, 255, 255, 60))
    p.fillPath(sw, sg)
    p.restore()
    edge = QLinearGradient(0, r.top(), 0, r.bottom())
    edge.setColorAt(0, QColor(255, 255, 255, 190)); edge.setColorAt(0.45, QColor(255, 255, 255, 70)); edge.setColorAt(1, QColor(255, 255, 255, 110))
    p.setPen(QPen(edge, 3.0)); p.setBrush(Qt.NoBrush); p.drawPath(path)
    if not full:
        box = S * (0.52 if shape == 'circle' else (0.62 if colour else 0.56))
        k = min(box / glyph.width(), box / glyph.height())
        gw, gh = glyph.width() * k, glyph.height() * k
        p.drawImage(QRectF((S - gw) / 2, (S - gh) / 2, gw, gh), glyph)
    p.end()
    return img


def build(dest, shape, style, log=None, force=False):
    QIcon.setThemeSearchPaths([d for d in ICON_DIRS if os.path.isdir(d)])
    QIcon.setThemeName(BASE_THEME if any(os.path.isdir(os.path.join(d, BASE_THEME)) for d in ICON_DIRS) else 'hicolor')
    QIcon.setFallbackThemeName('hicolor')
    tmp = dest + '.new'
    shutil.rmtree(tmp, ignore_errors=True)
    apps = os.path.join(tmp, '256x256', 'apps')
    os.makedirs(apps)
    done, skipped, made = 0, [], {}
    for desktop_file, name, label in app_entries():
        forced = (not name) or os.path.isabs(name)
        out_name = slug(name or desktop_file) if forced else name.replace('/', '_')
        if out_name not in made:
            try:
                img = make_tile(name, shape, style, label)
            except Exception:               # one odd icon must not stop the rest
                img = None
            if img is None:
                try:
                    img = make_tile('', shape, style, label)
                except Exception:
                    img = None
            if img is None:
                skipped.append(label); continue
            img.save(os.path.join(apps, out_name + '.png'))
            made[out_name] = True
            done += 1
        if forced and force and not force_launcher(desktop_file, name, out_name):
            skipped.append(label)
    open(os.path.join(tmp, 'index.theme'), 'w').write(
        '[Icon Theme]\nName=OREZ Glass\nComment=Black-and-white glass tiles made from each app\'s own icon\n'
        'Inherits=%s,breeze,hicolor\nDirectories=256x256/apps\n\n[256x256/apps]\nSize=256\nContext=Applications\nType=Scalable\nMinSize=16\nMaxSize=512\n' % BASE_THEME)
    shutil.rmtree(dest, ignore_errors=True)
    os.rename(tmp, dest)
    if log:
        log('%d icons made, %d left as they are' % (done, len(skipped)))
    return done, skipped


def switch_theme(name):
    try:
        subprocess.call(['kwriteconfig6', '--file', 'kdeglobals', '--group', 'Icons', '--key', 'Theme', name],
                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception:
        return False
    for pat in ('/usr/lib/*/libexec/plasma-changeicons', '/usr/libexec/plasma-changeicons', '/usr/lib/*/libexec/kf6/plasma-changeicons'):
        for exe in glob.glob(pat):
            try:
                subprocess.call([exe, name], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            except Exception:
                pass
            return True
    return False


def previous_theme():
    try:
        return open(os.path.join(CONF, 'icons.previous')).read().strip() or 'breeze-dark'
    except Exception:
        return 'breeze-dark'


def remember_previous():
    try:
        cur = subprocess.check_output(['kreadconfig6', '--file', 'kdeglobals', '--group', 'Icons', '--key', 'Theme'], text=True).strip()
    except Exception:
        cur = ''
    if cur and cur != 'OREZ-Glass':
        os.makedirs(CONF, exist_ok=True)
        open(os.path.join(CONF, 'icons.previous'), 'w').write(cur)


def apply(shape=None, style=None):
    s = settings()
    if shape: s['shape'] = shape
    if style: s['glyph'] = style
    save_settings(s)
    remember_previous()
    done, skipped = build(THEME_DIR, s['shape'], s.get('glyph', 'color'), force=True)
    switch_theme('OREZ-Glass')
    return done, skipped


def studio():
    from PySide6.QtWidgets import (QApplication, QComboBox, QGridLayout, QHBoxLayout, QLabel, QPushButton, QVBoxLayout, QWidget)
    app = QApplication(sys.argv)
    app.setApplicationName('OREZ Icon Studio'); app.setDesktopFileName('orez-icons')
    QIcon.setThemeSearchPaths([d for d in ICON_DIRS if os.path.isdir(d)])
    QIcon.setThemeName(BASE_THEME); QIcon.setFallbackThemeName('hicolor')
    s = settings()
    w = QWidget(); w.setWindowTitle('OREZ Icon Studio'); w.resize(620, 430)
    w.setStyleSheet('QWidget{background:#0c0c0d;color:#f2f2f2;font-size:13px} QPushButton{background:#18181a;border:1px solid #3a3a3c;border-radius:12px;padding:10px 16px}'
                    'QPushButton:hover{background:#242426} QPushButton#go{background:#ededed;color:#0a0a0a} QComboBox{background:#18181a;border:1px solid #3a3a3c;border-radius:10px;padding:6px 10px} QLabel#sub{color:#8c8c8c}')
    v = QVBoxLayout(w); v.setContentsMargins(24, 22, 24, 22); v.setSpacing(14)
    t = QLabel('Icon Studio'); t.setStyleSheet('font-size:20px;font-weight:600'); v.addWidget(t)
    sub = QLabel('Every app gets a glass tile with its own icon in its original colours (or white, if you prefer). Apps without an icon get their first letter.'); sub.setObjectName('sub'); sub.setWordWrap(True); v.addWidget(sub)
    row = QHBoxLayout(); row.addWidget(QLabel('Shape'))
    shape = QComboBox(); shape.addItems(['Squircle', 'Circle', 'Rounded square']); shape.setCurrentIndex(SHAPES.index(s.get('shape', 'squircle'))); row.addWidget(shape)
    row.addSpacing(18); row.addWidget(QLabel('Symbol'))
    STYLES = ('color', 'white', 'grey')
    style = QComboBox(); style.addItems(['Original colours', 'White', 'Grey shaded']); style.setCurrentIndex(STYLES.index(s.get('glyph', 'color')) if s.get('glyph', 'color') in STYLES else 0); row.addWidget(style); row.addStretch(); v.addLayout(row)
    grid = QGridLayout(); grid.setSpacing(14); v.addLayout(grid, 1)
    names = [n for n in app_icons() if not os.path.isabs(n)][:10]
    labels = []
    for i, n in enumerate(names):
        l = QLabel(); l.setAlignment(Qt.AlignCenter); l.setFixedSize(96, 96); grid.addWidget(l, i // 5, i % 5); labels.append(l)
    status = QLabel(''); status.setObjectName('sub'); v.addWidget(status)

    def refresh():
        for n, l in zip(names, labels):
            img = make_tile(n, SHAPES[shape.currentIndex()], STYLES[style.currentIndex()])
            if img is not None:
                l.setPixmap(QPixmap.fromImage(img).scaled(92, 92, Qt.KeepAspectRatio, Qt.SmoothTransformation))
    shape.currentIndexChanged.connect(lambda *_: refresh()); style.currentIndexChanged.connect(lambda *_: refresh())
    b = QHBoxLayout(); b.addStretch()
    classic = QPushButton('Classic icons'); go = QPushButton('Apply to all apps'); go.setObjectName('go'); b.addWidget(classic); b.addWidget(go); v.addLayout(b)

    def do_apply():
        status.setText('Working…'); app.processEvents()
        done, skipped = apply(SHAPES[shape.currentIndex()], STYLES[style.currentIndex()])
        status.setText('%d icons made. Log out and in once to see them everywhere.' % done)

    def do_classic():
        unforce_all(); switch_theme(previous_theme()); status.setText('Classic icons are back. Log out and in once to see them everywhere.')
    go.clicked.connect(do_apply); classic.clicked.connect(do_classic)
    refresh(); w.show()
    sys.exit(app.exec())


def main():
    a = sys.argv[1:]
    if a and a[0] in ('--apply', '--classic', '--build'):
        os.environ.setdefault('QT_QPA_PLATFORM', 'offscreen')
        from PySide6.QtGui import QGuiApplication
        app = QGuiApplication(sys.argv[:1])
        if a[0] == '--classic':
            print('restored launchers: %d' % unforce_all()); switch_theme(previous_theme()); print('classic'); return
        if a[0] == '--build':
            s = settings(); print(build(a[1], a[2] if len(a) > 2 else s['shape'], a[3] if len(a) > 3 else s.get('glyph', 'color'))[0]); return
        done, skipped = apply(None, a[1] if len(a) > 1 and a[1] in ('color', 'white', 'grey') else None)
        print('made=%d skipped=%d' % (done, len(skipped)))
        return
    studio()


if __name__ == '__main__':
    main()
