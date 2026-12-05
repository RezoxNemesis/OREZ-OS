#!/usr/bin/env python3
"""OREZ Live: one small helper that the desktop widgets ask for live facts and simple actions. Prints JSON.
Runs as the user. No network unless the owner switched weather on.

  orez-live all                 media + phone + toggles + notices for the cards and the Island
  orez-live home                weather line (if on) and time-of-day wallpaper (if on) for the ring clock
  orez-live media play|next|prev
  orez-live player <id> play|next|prev|seek <±s>|pos <s>|vol <0-100>|raise
  orez-live timer start <minutes> [label] | stop
  orez-live toggle night|creator|dnd
  orez-live phone ring|clip|files
  orez-live set weather|daywall|h24|seconds|gameAuto|hud|brief on|off
  orez-live dnd on|off
  orez-live brief
"""
import json, os, shutil, subprocess, sys, time

HOME = os.path.expanduser('~')
CONF = os.path.join(os.environ.get('XDG_CONFIG_HOME', os.path.join(HOME, '.config')), 'orez')
STATE = os.path.join(os.environ.get('XDG_STATE_HOME', os.path.join(HOME, '.local/state')), 'orez')
for d in (CONF, STATE):
    os.makedirs(d, exist_ok=True)
have = lambda c: shutil.which(c) is not None


def sh(cmd, t=4):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=t).stdout.strip()
    except Exception:
        return ''


DEFAULTS = {'weather': False, 'daywall': False, 'h24': False, 'seconds': False, 'gameAuto': True, 'hud': True, 'brief': True}
SETTABLE = tuple(DEFAULTS)


def opts():
    o = dict(DEFAULTS)
    try:
        o.update(json.load(open(os.path.join(CONF, 'live.json'))))
    except Exception:
        pass
    return o


def game():
    """Game Mode as the Island needs it: on, since, title, and the GPU's temperature and memory while it is on."""
    try:
        g = json.load(open(os.path.join(STATE, 'game.json')))
    except Exception:
        return {'on': False}
    out = {'on': True, 'since': g.get('since', 0), 'title': g.get('title', '')}
    if have('nvidia-smi'):
        def q():
            v = sh(['nvidia-smi', '--query-gpu=temperature.gpu,memory.used,memory.total,utilization.gpu', '--format=csv,noheader,nounits'], 3).split('\n')[0].split(',')
            try:
                return {'temp': int(v[0]), 'memUsed': int(v[1]), 'memTotal': int(v[2]), 'util': int(v[3])}
            except Exception:
                return {}
        out.update(cached('gpu.json', 4, q))
    return out


def cached(name, ttl, make):
    p = os.path.join(STATE, name)
    try:
        if time.time() - os.path.getmtime(p) < ttl:
            return json.load(open(p))
    except Exception:
        pass
    v = make()
    try:
        json.dump(v, open(p, 'w'))
    except Exception:
        pass
    return v


# ---------------------------------------------------------------- media (MPRIS)
def _bus():
    import dbus
    return dbus, dbus.SessionBus()


def media(action=None):
    out = {'ok': False, 'title': '', 'artist': '', 'art': '', 'playing': False, 'pos': 0, 'len': 0, 'player': ''}
    try:
        dbus, bus = _bus()
        names = [n for n in bus.list_names() if n.startswith('org.mpris.MediaPlayer2.')]
        best = None
        for n in names:
            try:
                o = bus.get_object(n, '/org/mpris/MediaPlayer2')
                props = dbus.Interface(o, 'org.freedesktop.DBus.Properties')
                st = str(props.Get('org.mpris.MediaPlayer2.Player', 'PlaybackStatus'))
                md = props.Get('org.mpris.MediaPlayer2.Player', 'Metadata')
                title = str(md.get('xesam:title', '')) if md else ''
                rank = (2 if st == 'Playing' else 1 if st == 'Paused' else 0, 1 if title else 0)
                if rank[0] > 0 and (best is None or rank > best[0]):
                    best = (rank, n, o, props, st, md)
            except Exception:
                continue
        if best is None:
            return out
        _, n, o, props, st, md = best
        if action in ('play', 'next', 'prev'):
            pl = dbus.Interface(o, 'org.mpris.MediaPlayer2.Player')
            {'play': pl.PlayPause, 'next': pl.Next, 'prev': pl.Previous}[action]()
            time.sleep(0.25)
            st = str(props.Get('org.mpris.MediaPlayer2.Player', 'PlaybackStatus'))
            md = props.Get('org.mpris.MediaPlayer2.Player', 'Metadata')
        art = md.get('xesam:artist', []) if md else []
        try:
            pos = int(props.Get('org.mpris.MediaPlayer2.Player', 'Position')) / 1e6
        except Exception:
            pos = 0
        out.update(ok=True, title=str(md.get('xesam:title', '')) or 'Playing', artist=', '.join(str(a) for a in art) if art else '',
                   art=str(md.get('mpris:artUrl', '')), playing=(st == 'Playing'), pos=pos,
                   len=int(md.get('mpris:length', 0)) / 1e6 if md else 0, player=n.split('.')[3] if len(n.split('.')) > 3 else '')
    except Exception:
        if have('playerctl'):
            if action in ('play', 'next', 'prev'):
                sh(['playerctl', {'play': 'play-pause', 'next': 'next', 'prev': 'previous'}[action]])
            st = sh(['playerctl', 'status'])
            if st in ('Playing', 'Paused'):
                out.update(ok=True, title=sh(['playerctl', 'metadata', 'title']) or 'Playing', artist=sh(['playerctl', 'metadata', 'artist']),
                           art=sh(['playerctl', 'metadata', 'mpris:artUrl']), playing=(st == 'Playing'))
    return out


def players(act_id=None, action=None, arg=None):
    """Every media player on this PC (music apps, and browsers playing a video in the background), newest playing first."""
    out = []
    try:
        dbus, bus = _bus()
    except Exception:
        return out
    for n in sorted(x for x in bus.list_names() if x.startswith('org.mpris.MediaPlayer2.')):
        try:
            o = bus.get_object(n, '/org/mpris/MediaPlayer2')
            props = dbus.Interface(o, 'org.freedesktop.DBus.Properties')
            P_ = 'org.mpris.MediaPlayer2.Player'
            if act_id == n and action:
                pl = dbus.Interface(o, P_)
                md0 = props.Get(P_, 'Metadata')
                if action == 'play': pl.PlayPause()
                elif action == 'next': pl.Next()
                elif action == 'prev': pl.Previous()
                elif action == 'seek': pl.Seek(dbus.Int64(int(float(arg or 0) * 1e6)))
                elif action == 'pos' and md0 and 'mpris:trackid' in md0: pl.SetPosition(md0['mpris:trackid'], dbus.Int64(int(float(arg or 0) * 1e6)))
                elif action == 'vol': props.Set(P_, 'Volume', dbus.Double(max(0.0, min(1.0, float(arg or 0) / 100.0))))
                elif action == 'raise': dbus.Interface(o, 'org.mpris.MediaPlayer2').Raise()
                time.sleep(0.2)
            st = str(props.Get(P_, 'PlaybackStatus'))
            if st not in ('Playing', 'Paused'):
                continue
            md = props.Get(P_, 'Metadata') or {}
            def g(key, default):
                try: return props.Get(P_, key)
                except Exception: return default
            try: ident = str(props.Get('org.mpris.MediaPlayer2', 'Identity'))
            except Exception: ident = n.split('.')[3] if len(n.split('.')) > 3 else 'Player'
            art = md.get('xesam:artist', [])
            vol = g('Volume', -1)
            out.append({'id': n, 'app': ident, 'title': str(md.get('xesam:title', '')) or ident, 'artist': ', '.join(str(a) for a in art) if art else '',
                        'art': str(md.get('mpris:artUrl', '')), 'playing': st == 'Playing', 'pos': int(g('Position', 0)) / 1e6,
                        'len': int(md.get('mpris:length', 0)) / 1e6, 'seek': bool(g('CanSeek', False)), 'next': bool(g('CanGoNext', False)),
                        'vol': int(round(float(vol) * 100)) if vol != -1 else -1})
        except Exception:
            continue
    out.sort(key=lambda p: (0 if p['playing'] else 1, p['app']))
    return out[:4]


# ---------------------------------------------------------------- timer
def timer(action=None, arg=None, label=None):
    p = os.path.join(STATE, 'timer.json')
    if action == 'start':
        try: mins = max(1, min(600, int(float(arg or 25))))
        except ValueError: mins = 25
        json.dump({'end': time.time() + mins * 60, 'total': mins * 60, 'label': label or ('%d min timer' % mins)}, open(p, 'w'))
    elif action == 'stop':
        try: os.remove(p)
        except OSError: pass
    try:
        t = json.load(open(p))
    except Exception:
        return {'active': False, 'left': 0, 'total': 0, 'label': ''}
    left = t['end'] - time.time()
    if left <= 0:
        try: os.remove(p)
        except OSError: pass
        if have('notify-send'):
            sh(['notify-send', '-a', 'OREZ Island', '-i', 'orez-control', '-u', 'critical', 'Time is up', t.get('label', 'Timer finished')])
        for snd in ('/usr/share/sounds/ocean/stereo/alarm-clock-elapsed.oga', '/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga', '/usr/share/sounds/freedesktop/stereo/complete.oga'):
            if os.path.exists(snd) and have('pw-play'):
                subprocess.Popen(['pw-play', snd], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True); break
        return {'active': False, 'left': 0, 'total': t.get('total', 0), 'label': t.get('label', ''), 'done': True}
    return {'active': True, 'left': int(left), 'total': t.get('total', 0), 'label': t.get('label', '')}


# ---------------------------------------------------------------- phone (KDE Connect)
def _phone():
    d = {'ok': have('kdeconnect-cli'), 'id': '', 'name': '', 'battery': -1, 'charging': False}
    if not d['ok']:
        return d
    for line in sh(['kdeconnect-cli', '-a', '--id-name-only'], 6).splitlines():
        parts = line.strip().split(' ', 1)
        if len(parts) == 2 and parts[0]:
            d['id'], d['name'] = parts[0], parts[1]
            break
    if d['id']:
        for q in ('qdbus6', 'qdbus-qt6', 'qdbus'):
            if have(q):
                base = [q, 'org.kde.kdeconnect', '/modules/kdeconnect/devices/%s/battery' % d['id']]
                try:
                    d['battery'] = int(sh(base + ['org.kde.kdeconnect.device.battery.charge']))
                except ValueError:
                    pass
                d['charging'] = sh(base + ['org.kde.kdeconnect.device.battery.isCharging']) == 'true'
                break
    return d


def phone(action=None):
    d = cached('phone.json', 30, _phone)
    if action and d.get('id'):
        if action == 'ring':
            sh(['kdeconnect-cli', '-d', d['id'], '--ring'], 8)
        elif action == 'clip':
            sh(['kdeconnect-cli', '-d', d['id'], '--send-clipboard'], 8)
        elif action == 'files':
            subprocess.Popen(['xdg-open', 'kdeconnect://' + d['id']], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    elif action == 'open' or (action and not d.get('id')):
        for app in ('kdeconnect-app', 'kdeconnect-settings'):
            if have(app):
                subprocess.Popen([app], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
                break
    return d


# ---------------------------------------------------------------- toggles
def _control():
    sys.path.insert(0, '/usr/lib/orez')
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import control
    return control


def dnd_get():
    v = sh(['kreadconfig6', '--file', 'plasmanotifyrc', '--group', 'DoNotDisturb', '--key', 'Until']) if have('kreadconfig6') else ''
    return bool(v) and v[:19] > time.strftime('%Y-%m-%dT%H:%M:%S')


def dnd_set(on):
    if not have('kwriteconfig6'):
        return
    base = ['kwriteconfig6', '--notify', '--file', 'plasmanotifyrc', '--group', 'DoNotDisturb', '--key', 'Until']
    if on:   # until tomorrow morning, so it can never stay on by accident for days
        t = time.localtime(time.time() + 86400)
        sh(base + [time.strftime('%Y-%m-%dT08:00:00', t)])
    else:
        sh(base + ['--delete'])


def toggles(which=None):
    try:
        c = _control()
    except Exception:
        return {'night': None, 'creator': None, 'dnd': dnd_get()}
    if which == 'night':
        c.night_set(not c.night_get())
    elif which == 'creator':
        c.creator_set(not c.creator_get())
    elif which == 'dnd':
        dnd_set(not dnd_get())
    return {'night': c.night_get(), 'creator': c.creator_get(), 'dnd': dnd_get()}


# ---------------------------------------------------------------- weather and wallpaper by time of day
def _weather():
    if not have('curl'):
        return {'ok': False}
    raw = sh(['curl', '-s', '-m', '6', 'https://wttr.in/?format=%t|%C&m'], 8)
    if '|' not in raw or len(raw) > 60 or '<' in raw:
        return {'ok': False}
    t, c = raw.split('|', 1)
    return {'ok': True, 'text': '%s, %s' % (t.replace('+', '').strip(), c.strip().lower())}


def brief():
    """The morning brief the Island shows once a day: the date, the weather (when it is on), yesterday's play time."""
    now = time.localtime()
    h = now.tm_hour
    hello = 'Good morning' if 4 <= h < 12 else 'Good afternoon' if h < 17 else 'Good evening'
    bits = [time.strftime('%A %-d %b', now)]
    o = opts()
    if o.get('weather'):
        w = cached('weather.json', 1800, _weather)
        if w.get('ok'):
            bits.append(w['text'])
    y = time.strftime('%Y-%m-%d', time.localtime(time.time() - 86400))
    played = 0
    try:
        for line in open(os.path.join(STATE, 'game-log.jsonl')):
            e = json.loads(line)
            if time.strftime('%Y-%m-%d', time.localtime(e['end'])) == y:
                played += e.get('minutes', 0)
    except Exception:
        pass
    if played:
        bits.append('played %s yesterday' % ('%d h %d min' % divmod(played, 60) if played >= 60 else '%d min' % played))
    return {'title': hello, 'sub': '  ·  '.join(bits), 'day': time.strftime('%Y-%m-%d', now)}


DAYWALL = [(5, 8, 'OREZ-Ink-RingDusk'), (8, 12, 'OREZ-Ink-CliffWanderer'), (12, 17, 'OREZ-Ink-VillageDay'),
           (17, 20, 'OREZ-Ink-GateOfWorlds'), (20, 24, 'OREZ-Ink-MoonTree'), (0, 5, 'OREZ-Ink-MoonRiver')]


def daywall():
    h = time.localtime().tm_hour
    name = next((n for a, b, n in DAYWALL if a <= h < b), 'OREZ-Ink-MoonTree')
    mark = os.path.join(STATE, 'daywall.last')
    try:
        if open(mark).read().strip() == name:
            return name
    except Exception:
        pass
    img = '/usr/share/wallpapers/%s/contents/images/1920x1080.jpg' % name
    if os.path.exists(img) and have('plasma-apply-wallpaperimage'):
        sh(['plasma-apply-wallpaperimage', img], 10)
        open(mark, 'w').write(name)
    return name


def notices():
    for exe in ('orez-today', os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../bin/orez-today')):
        raw = sh([exe], 12)
        if raw.startswith('['):
            try:
                return json.loads(raw)
            except Exception:
                pass
    return []


def main():
    a = sys.argv[1:] or ['all']
    if a[0] == 'media':
        print(json.dumps(media(a[1] if len(a) > 1 else None)))
    elif a[0] == 'player' and len(a) > 2:
        print(json.dumps({'players': players(a[1], a[2], a[3] if len(a) > 3 else None)}))
    elif a[0] == 'timer':
        print(json.dumps({'timer': timer(a[1] if len(a) > 1 else None, a[2] if len(a) > 2 else None, ' '.join(a[3:]) if len(a) > 3 else None)}))
    elif a[0] == 'toggle':
        print(json.dumps(toggles(a[1] if len(a) > 1 else None)))
    elif a[0] == 'phone':
        print(json.dumps(phone(a[1] if len(a) > 1 else None)))
    elif a[0] == 'dnd' and len(a) > 1:
        dnd_set(a[1] == 'on'); print(json.dumps({'dnd': dnd_get()}))
    elif a[0] == 'set' and len(a) > 2 and a[1] in SETTABLE:
        o = opts(); o[a[1]] = (a[2] == 'on'); json.dump(o, open(os.path.join(CONF, 'live.json'), 'w'))
        if a[1] == 'daywall' and o['daywall']:
            try: os.remove(os.path.join(STATE, 'daywall.last'))
            except OSError: pass
            daywall()
        print(json.dumps(o))
    elif a[0] == 'opts':
        print(json.dumps(opts()))
    elif a[0] == 'brief':
        print(json.dumps(brief()))
    elif a[0] == 'home':
        o = opts(); out = {'opts': o, 'weather': {'ok': False}}
        if o.get('weather'):
            out['weather'] = cached('weather.json', 1800, _weather)
        if o.get('daywall'):
            out['wallpaper'] = daywall()
        print(json.dumps(out))
    else:
        pl = players()
        best = pl[0] if pl else None
        md = {'ok': bool(best), 'title': best['title'] if best else '', 'artist': best['artist'] if best else '', 'art': best['art'] if best else '',
              'playing': bool(best and best['playing']), 'pos': best['pos'] if best else 0, 'len': best['len'] if best else 0, 'player': best['id'] if best else ''}
        print(json.dumps({'media': md, 'players': pl, 'timer': timer(), 'phone': phone(), 'toggles': toggles(), 'notices': cached('notices.json', 120, notices),
                          'game': game(), 'opts': opts()}))


if __name__ == '__main__':
    main()
