#!/usr/bin/env python3
"""OREZ Game Mode: gives a game the PC, then hands everything back.

  orez-game on [title]   performance power profile, file indexing paused, sleep held off,
                         notifications silenced, other apps' CPU and disk share lowered
  orez-game off          everything back as it was; prints the session summary
  orez-game status       JSON for the Island
  orez-game auto on|off  start it by itself when a game fills the screen (the Island watches)
  orez-game hud on|off|toggle   the small strip over a full-screen game
  orez-game last         the last finished session

Every change is a runtime change for this login only: a reboot, or `orez-game off`, puts it back.
"""
import json, os, shutil, signal, subprocess, sys, time

HOME = os.path.expanduser('~')
STATE = os.path.join(os.environ.get('XDG_STATE_HOME', os.path.join(HOME, '.local/state')), 'orez')
CONF = os.path.join(os.environ.get('XDG_CONFIG_HOME', os.path.join(HOME, '.config')), 'orez')
G = os.path.join(STATE, 'game.json')
LOG = os.path.join(STATE, 'game-log.jsonl')
os.makedirs(STATE, exist_ok=True)

BG_WEIGHT = 30          # other apps get this CPU/IO share (normal is 100) while a game runs


def have(c):
    return shutil.which(c) is not None


def out(cmd, t=5):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=t).stdout.strip()
    except Exception:
        return ''


def run(cmd, t=6):
    try:
        return subprocess.run(cmd, capture_output=True, timeout=t).returncode == 0
    except Exception:
        return False


def load():
    try:
        return json.load(open(G))
    except Exception:
        return None


def opts():
    try:
        return json.load(open(os.path.join(CONF, 'live.json')))
    except Exception:
        return {}


def set_opt(k, v):
    o = opts(); o[k] = v
    os.makedirs(CONF, exist_ok=True)
    json.dump(o, open(os.path.join(CONF, 'live.json'), 'w'))


def app_units():
    """Running app scopes/services of this user (each app KDE starts gets its own unit)."""
    s = out(['systemctl', '--user', 'list-units', '--type=scope,service', '--state=running', '--no-legend', '--plain'])
    units = []
    for line in s.splitlines():
        u = line.split()[0] if line.split() else ''
        if u.startswith('app-') and not u.startswith('app-org.kde.plasmashell') and 'kwin' not in u:
            units.append(u)
    return units


def is_game_unit(u):
    lu = u.lower()
    return any(k in lu for k in ('steam', 'proton', 'wine', 'lutris', 'heroic', 'gamescope', 'retroarch', 'minecraft', 'bottles', 'itch'))


def weight(u, w):
    return run(['systemctl', '--user', 'set-property', '--runtime', u, f'CPUWeight={w}', f'IOWeight={w}'])


def dnd(on):
    live = '/usr/lib/orez/live.py'
    if os.path.exists(live):
        run([sys.executable, live, 'dnd', 'on' if on else 'off'])


def on(title=''):
    g = load()
    if g:
        print(json.dumps({'on': True, 'already': True, **g})); return
    g = {'since': int(time.time()), 'title': title[:60], 'lowered': [], 'profile': '', 'dnd': False}
    if have('powerprofilesctl'):
        g['profile'] = out(['powerprofilesctl', 'get']) or 'balanced'
        run(['powerprofilesctl', 'set', 'performance'])
    if have('balooctl6'):
        run(['balooctl6', 'suspend'])
    if have('systemd-inhibit'):
        p = subprocess.Popen(['systemd-inhibit', '--what=sleep:idle', '--who=OREZ Game Mode', '--why=Playing', 'sleep', 'infinity'],
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        g['inhibit'] = p.pid
    for u in app_units():
        if is_game_unit(u):
            weight(u, 400)
            g.setdefault('raised', []).append(u)
        elif weight(u, BG_WEIGHT):
            g['lowered'].append(u)
    # the notifications stay quiet while you play, unless they were already quiet
    try:
        g['dnd'] = not json.loads(out([sys.executable, '/usr/lib/orez/live.py', 'all'])).get('toggles', {}).get('dnd', False)
    except Exception:
        g['dnd'] = True
    if g['dnd']:
        dnd(True)
    json.dump(g, open(G, 'w'))
    print(json.dumps({'on': True, **g}))


def off():
    g = load()
    if not g:
        print(json.dumps({'on': False})); return
    if g.get('profile') and have('powerprofilesctl'):
        run(['powerprofilesctl', 'set', g['profile']])
    if have('balooctl6'):
        run(['balooctl6', 'resume'])
    try:
        os.kill(int(g.get('inhibit', 0)), signal.SIGTERM)
    except Exception:
        pass
    for u in g.get('lowered', []) + g.get('raised', []):
        weight(u, 100)
    if g.get('dnd'):
        dnd(False)
    try:
        os.remove(G)
    except Exception:
        pass
    end = int(time.time())
    s = {'title': g.get('title', ''), 'start': g['since'], 'end': end, 'minutes': round((end - g['since']) / 60)}
    try:
        with open(LOG, 'a') as f:
            f.write(json.dumps(s) + '\n')
    except Exception:
        pass
    today = time.strftime('%Y-%m-%d')
    s['todayMinutes'] = sum(e['minutes'] for e in history() if time.strftime('%Y-%m-%d', time.localtime(e['end'])) == today)
    print(json.dumps({'on': False, 'summary': s}))


def history():
    out_ = []
    try:
        for line in open(LOG):
            try:
                out_.append(json.loads(line))
            except Exception:
                pass
    except Exception:
        pass
    return out_[-200:]


def status():
    g = load()
    o = opts()
    print(json.dumps({'on': bool(g), 'since': (g or {}).get('since', 0), 'title': (g or {}).get('title', ''),
                      'auto': o.get('gameAuto', True), 'hud': o.get('hud', True)}))


def main(a):
    if not a or a[0] in ('-h', '--help', 'help'):
        print(__doc__); return
    c = a[0]
    if c == 'on':
        on(' '.join(a[1:]))
    elif c == 'off':
        off()
    elif c == 'toggle':
        off() if load() else on(' '.join(a[1:]))
    elif c == 'status':
        status()
    elif c == 'auto' and len(a) > 1:
        set_opt('gameAuto', a[1] == 'on'); print('auto game mode', a[1])
    elif c == 'hud' and len(a) > 1:
        v = (not opts().get('hud', True)) if a[1] == 'toggle' else (a[1] == 'on')
        set_opt('hud', v); print('game HUD', 'on' if v else 'off')
    elif c == 'last':
        h = history(); print(json.dumps(h[-1] if h else {}))
    else:
        print(__doc__, file=sys.stderr); sys.exit(2)


if __name__ == '__main__':
    main(sys.argv[1:])
