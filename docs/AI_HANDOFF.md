## 3.3.3-1 (2026-12-04, session 0158cH9v5U2WaggpbJKM8TQG) — built, NOT yet hardware-tested

HARDWARE EVIDENCE for 3.3.2 (read from `orez-open-log.txt` on the PC): **glass folder root cause found.** Every folder app had been added from `~/Desktop/*.desktop`, and the owner then removed those desktop shortcuts, so the stored path no longer existed (`missing /home/vikas/Desktop/blender_blender.desktop`). The old openers exited silently on a missing file. 3.3.2's "find the same file name in the launcher folders" fixed it: `started (widget, scope)` for VideoStudio, Blender, Info Centre and a Steam game. The scope route works; the link route was never needed. Report also shows Pulse running, and both QML modules (`org/kde/taskmanager`, `org/kde/plasma/private/mpris`) present.

3.3.3:
- Picker (`orez-home-data --all`) no longer offers a Desktop shortcut when the same launcher is installed; `orez-open` keeps a copy of Desktop-only launchers in `~/.local/share/orez/launchers` and looks there too.
- Island, owner's request: it must not show while the thing that plays (YouTube) is on screen, only when that window is minimised/covered; and its hidden form is a black block at the top middle ("Dynamic Island"); a click brings the normal pill back. `Wins.qml` now also gives the front window's title/app and all non-minimised windows. `IslandView.playerOnScreen`: front window title contains the track title (browsers match by title only, so another tab does not count), or a non-browser app name matches, or such a window is open while the front window is not maximised. Mode `mini` is now the black block (124x34, no rim, small ring and bars): used while playerOnScreen or a maximised window is in front. Click sets `woken = 8` s (pill), counts down once the mouse leaves. Full-screen front window still hides everything. Dialog y 14 -> 8.
- Doctor prints whether QtMultimedia / QtWebEngine QML, ffmpeg, mpv, node exist (owner asked for a CodeScape nature video as live wallpaper; needed to choose how to play it). NOT started.

## 3.3.2-1 (2026-12-04, session 0158cH9v5U2WaggpbJKM8TQG) — built, NOT yet hardware-tested

Owner after 3.3.1: Island "not smart enough to know when to hide, when to come back", no smooth change from pill to panel, slow to appear; glass folder apps STILL do not open ("the apps just can adjust the position").

Evidence gathered: `orez-report.txt` of 15:51 (written by the update itself, before he tried) shows 3.3.1-1 installed, `gio`, `kioclient`, `kstart` all present, open log empty. Clicks reproduced offscreen with QtTest: `FolderPanel` and `FolderView` DO emit `launch` with the right path. Two different openers (kioclient, then own Popen) both "failed", so the cause is probably upstream of the opener or common to both. ROOT CAUSE NOT FOUND. Found on the way:
- **Updates never reloaded plasmashell.** Widget QML is read once per login, so widget changes only arrived after his next login. `orez-experience-firstrun --again` now, on a PC that already has Glass, skips the yes/no, runs the fix-ups and restarts only plasmashell (`systemctl --user --no-block restart plasma-plasmashell.service`, else `plasmashell --replace`); result in `~/.config/orez/shell-reload.log` and the report (`shell_reload:`).
- Anything a widget starts through the executable engine lives in plasmashell's cgroup. `orez-open` now starts apps in their own scope (`systemd-run --user --scope`), falling back to a plain start, then `kioclient exec`, then `gio launch`. Still true for `orez-control` / `orez-pulse --show` started from widgets: they close when the shell reloads.

Changes:
- `orez-open`: logs `asked …` first and every outcome; copies the last 60 log lines to `<Videos>/VideoStudio/Claude outputs/OREZ/orez-open-log.txt` so the next session can READ what happened without asking the owner; desktop notification when an app could not be opened; finds a launcher by file name if its path moved; prints ok/fail.
- Second, separate way to launch: `orez-open.desktop` handles `orez:open?p=<path>` (only launchers inside the normal launcher folders). The folder widget waits 1.8 s for ok/fail from the first way, else calls `Qt.openUrlExternally("orez:…")`. The log says `widget` or `link`, so the report shows which way works on his PC.
- Folder widget: clicking ANY app icon opens the app (before: only big tiles; small ones opened the folder). The glass, `+N` and the folder's name open the folder.
- Island (`IslandView.qml` rewritten top half): modes hidden / mini / pill / panel. Hidden when nothing to say or the front window is full screen; paused 20 s -> gone until it plays again; update note 14 s; Creator Mode 8 s. Mini (96x40, moving bars or timer time) while the front window is maximised and the mouse is elsewhere; hover grows it; a new track shows the full pill 5 s. Size, corner and content cross-fade are animated (280 ms), appear/disappear fades and scales (230 ms). Panel folds 5 s after the mouse leaves.
- `Wins.qml` (org.kde.taskmanager TasksModel: activeTask IsFullScreen/IsMaximized) and `Mpris.qml` (org.kde.plasma.private.mpris, used ONLY as a doorbell to poll at once) are loaded by Loader; if either fails the Island works as before. NEITHER IS HARDWARE-TESTED; the report prints whether the modules exist. Idle poll 12 s -> 6 s.

Tested in workspace only: opener (dedupe, link refuse, moved launcher, fallback), folder clicks (QtTest), Island state machine and transition (offscreen, design render). NEXT SESSION: stage and read `orez-open-log.txt` and `orez-report.txt` first.

## 2026-12-04 orez-experience 3.3.1-1: Pulse start failure fixed

Hardware evidence (report 15:43, 3.3.0-1 installed): `orez-pulse[…]: ModuleNotFoundError: No module named 'PySide6.QtNetwork'`, `pulse running: 0`. Cause: the single-instance change of 3.0.6 imported QtNetwork, which is not installed (only python3-pyside6.qtwidgets is a dependency). Fix: single instance through a Unix socket from Python's standard library plus `QSocketNotifier` (QtCore).
Second report from the owner at the same time: clicking an app inside a glass folder does nothing. Cause NOT confirmed on hardware. The launch went through `orez-open`, which relied on `kioclient exec` (never tested on the PC). `orez-open` is now a Python script that reads the launcher's Exec line itself and starts the program, logs every attempt to `~/.local/state/orez/open.log`, and Scenes use it too; the doctor prints that log and which helpers exist, so the next report shows whether the click reaches the opener at all.
RULE: this package may import only PySide6.QtCore, QtGui, QtWidgets. Every other Qt module must be checked on the PC first or avoided.
Also confirmed by that report: 3.3.0 fix run `tray=ok-own clock=ok bars=3`, `tabbox=thumbnail_grid` set, `orez-live all` returns players and timer on the PC.

## 2026-12-04 OREZ 3.3: live wallpapers, orez-experience 3.3.0-1

Owner asked for five live wallpapers with motion. Built as one Plasma wallpaper plugin `org.orez.live` (`/usr/share/plasma/wallpapers/org.orez.live`): `LiveScene.qml` draws an OREZ ink painting with a very slow zoom and light code-drawn movement (petals, twinkling stars, drifting mist, fireflies, breathing glow on moon and lamps, an occasional shooting star). Scenes: Sleeping Under the Tree, Moon Tree, Moon River, Village Night, Ring at Dusk. No video files.
- `orez-livewall [1-5|off]` (menu without argument) switches the desktop's wallpaper plugin through Plasma scripting and remembers the previous plugin for "off". Entries: Control Centre tile, ring clock right-click.
- Cost: animations run all the time (a few dozen items, one scaled image); told the owner to switch to Still before heavy renders. Not measured on hardware.
- 3.2 (Island panel, timer, dock clean, Alt+Tab grid) is included; whether the owner installed 3.2 separately is unknown.
Evidence (container): 300 frames of the five scenes captured from the real QML offscreen and encoded as `OREZ_live_wallpapers_preview.mp4` (about 10 fps capture, so choppier than the real thing); chooser script output parsed. NOT hardware-tested: `WallpaperItem` wrapper, `config.qml`, plugin switching by script.

## 2026-12-04 OREZ 3.2: orez-experience 3.2.0-1

Hardware evidence before this build (report 15:13): 3.1.0-1 installed through the Update Centre; `fixes: tray=ok-own clock=ok bars=3 cards=resized`; `orez-live all` runs on the PC (python dbus 1.4.0 present, KDE Connect installed but no phone linked, night light reads true); no QML errors from OREZ widgets in the journal; owner refers to the Island showing music at the top centre, so `IslandDialog` works on Plasma 6.6.7. The blank first dock icon is a corrupt `launchers` entry written by the 2.0 setup (tooltip shows a piece of the list).

Owner's plan for this update: a proper Island with direct controls for music and for video playing in the background; his new wallpaper; further improvements chosen by the agent.
- Island: pill shows the main thing (timer, heavy GPU work, playing or paused media, update, Creator Mode) with play and next on it; a click opens a panel with every MPRIS player (up to four): cover, title, app, draggable seek bar, previous, −10 s, play, +10 s, next, the player's own volume, "Open" (raise the app), and a timer row (5, 15, 25, 45, 60 min; rings and notifies at the end). Closes with its arrow or after 25 s without the mouse on it.
- `orez-live player <id> …` and `orez-live timer …`; `all` now also returns `players` and `timer`.
- Wallpaper `OREZ-Ink-SleepingUnderTheTree` added to the set (not applied automatically).
- Alt+Tab switched once to KWin's `thumbnail_grid` layout.
- `orez-dock clean` (asked first, bar copy saved first) removes launcher entries that point to nothing; Control Centre tile.
Evidence (container): `orez-live timer/all` run; Island pill, timer pill and open panel rendered offscreen (`OREZ_3.2_island_render.png`); JS and shell syntax; upgrade simulated. NOT hardware-tested: MPRIS seek/SetPosition/Volume/Raise per player (browsers often report no Volume and cannot be raised), dialog resize when the panel opens, timer sound, `orez-dock clean`, the Alt+Tab layout name.

## 2026-12-04 15:11 owner report: Update Centre works on hardware

Owner states he installs updates through Control Centre → Check for update: it finds the newest file in `Videos/VideoStudio/Claude outputs/OREZ/`, he types his password, and the update takes effect without a restart. So `orez-install-update` + `update-helper` (pkexec) + the setup re-run are hardware-confirmed by the owner (no log read by the agent). Delivery from now on: put the new `.deb` in that folder and tell him to press Check for update.

## 2026-12-04 OREZ 3.1: orez-experience 3.1.0-1

Hardware evidence before this build (owner's full screenshot at 14:57 with 3.0.6): three floating pill bars that no longer overlap, ring clock clear of the icons, cards with live values, a glass folder made by the owner with two big tiles (so the folder window and app picker work on Plasma 6.6.7), icons in colour. Owner: "now it's really good" and asked for the next ideas; he approved all of them from a reference picture (`OREZ_next_ideas_reference.jpg`).

New in 3.1:
- `orez-live` (`/usr/lib/orez/live.py`): media through MPRIS (python dbus, playerctl fallback), phone through `kdeconnect-cli` + battery over qdbus, switches (night light, Creator Mode, do-not-disturb until 08:00 next day via `plasmanotifyrc [DoNotDisturb] Until`), opt-in weather (wttr.in through curl, cached 30 min) and opt-in wallpaper by time of day.
- Cards widget: quick switches, Now Playing, Nexus, plus System and Today; polls `orez-live all` every 4 s while music plays, else 12 s.
- OREZ Island: `IslandDialog.qml` (PlasmaCore.Dialog, OSD type, top centre, no focus) shows, in this order, long heavy GPU work, the playing song, an OREZ update waiting, Creator Mode; hidden when nothing applies; can be switched off from the cards' right-click menu.
- Ring clock: outer day ring with sun or moon; weather line when switched on. Right-click: new folder, new note, weather, wallpaper by time.
- `org.orez.note` quick note; `orez-folder note`.
- Folder cells 62 px with larger icons; dock height 76.
- Weather and wallpaper-by-time are OFF until the owner switches them on (network use and changing his chosen wallpaper need his choice).
- Not built: dock icon that grows under the mouse (needs an own dock); render progress from Blender or VideoStudio in the Island (only a GPU-busy guess).

Evidence (container): `orez-live all/home/toggle` run without the desktop services (all report not available, no crash); full-desktop offscreen render of the 3.1 views (`OREZ_3.1_design_render.png`); JS and shell syntax; upgrade simulated over the stand-in base. NOT hardware-tested: MPRIS and KDE Connect calls, DND key, Island dialog placement, cards re-add with tasks carried over.

## 2026-12-04 orez-experience 3.0.6-1

Hardware evidence after 3.0.5 (owner's crop at 14:41): notices appear bottom right (fixed); icons are in colour on glass tiles (fixed). New problem: the right bar is so wide that it lies on top of the centred dock.
- Causes seen in the picture: tray icons enlarged (`scaleIconsToFit=true`, my own change in 3.0.4), two OREZ Pulse tray icons (each click on the System card started another `orez-pulse --show`), large clock text.
- Fixes: `scaleIconsToFit=false`; clock `autoFontAndSize=false`, `fontSize=13`; Pulse is single-instance (QLocalServer; a second start asks the first to show).
- Still open: first dock launcher shows a blank page (launcher `orez-settings.desktop`; not yet understood). Strip under a maximised XWayland window after the bars switched to dodge mode: owner asked to re-check after re-login.
Status: built, upgrade simulated in a container; not hardware-tested.

## 2026-12-04 orez-experience 3.0.5-1

Hardware evidence after 3.0.4 (report 14:34, owner's crop at 14:38): `fixes: tray-fail:TypeError … clock=ok bars=3 home=moved icons=made=206`; the bars now float with pill corners. New problem: notification popups are cut off at the left screen edge (popup position "close to widget", and the bell now lives in the small left bar).
- Fix: `plasmanotifyrc [Notifications] PopupPosition=BottomRight` (key confirmed in plasma-workspace `notificationsettings.kcfg`), written with `kwriteconfig6 --notify`.
- Tray: his Plasma has no `SystrayContainmentId`; the fix now writes `hiddenItems` on the tray widget itself when no inner containment exists.
- Home widget is re-placed only once (`MOVE_HOME`), so a clock the owner has moved stays where he put it.
- Bubble: signal handler parameter warning fixed; `orez-status` falls back to the active connection name when the scan list is empty.
Status: built, upgrade simulated in a container; not hardware-tested.

## 2026-12-04 first hardware result of 3.0 Glass and fixes: orez-experience 3.0.4-1

Hardware evidence (owner's screenshots at 14:21 and 14:24, report of 14:19): 3.0.3-1 installed; layout script result `left=made tray-hide-fail right=made home=added cards=added`; three bars DO sit side by side on the bottom edge; ring clock, cards, bubbles, quick buttons, glass icons (100 made), wallpaper all appeared; sensors and `orez-status` return real values.

Problems seen, with cause:
- Bars not floating and still visible under a maximised window, wallpaper showing between them. Cause (read in plasma-desktop `Panel.qml`): a normal panel de-floats whenever a window touches it; only panels whose visibility mode is not NormalPanel always float. Fix: `hiding = "dodgewindows"`, `opacity = "translucent"`, plus `solid/` theme frames.
- Tray still showed Wi-Fi and volume: `SystrayContainmentId` was not there yet when the panel had just been created. Fix: set `hiddenItems` in the fix-up run, when it exists.
- Ring clock sat on top of his desktop icons (left three columns). Widget geometry cannot be set by script (`Widget::setGeometry` is a no-op), so the fix removes and re-adds the Home widget further right.
- Owner does not want black-and-white icons: default icon style is now "color" (the app's own icon in its colours on the glass tile; an icon that is already a full plate fills the tile). White and grey remain in Icon Studio.
- Bar-only launchers (NoDisplay) got no tile: now included.
- "Disk nearly full" fired at 34 GB free: now only under 15 GB.
- Clock on the right bar showed the date in two lines: `showDate=false`.

Mechanism: `/usr/share/orez/glass-fix.js` + `fixes()` in the setup; mark `glass-fixes-3.0.4.done`. For a user who already accepted Glass it runs once at the next login without a question and shows a notice.

Status: source implemented, package built, upgrade simulated in a container over a stand-in base. The fixes themselves are NOT hardware-tested (dodge mode, tray hiding, widget re-add).

## 2026-12-04 install failure fixed: orez-experience 3.0.3-1

- Symptom on the owner's PC: Discover "Package failed to install" for 3.0.1 and 3.0.2.
- Root cause: the installed `orez-shell 0.2.0-1` was built from branch `build/update-1`, not from `main` (0.1.0-4). That base already owns `/usr/bin/orez-update`, `/usr/share/applications/orez-update.desktop` and `/usr/share/icons/hicolor/scalable/apps/orez-update.svg`; dpkg refuses to overwrite files of another package.
- Fix: this package's Update Centre is now `orez-install-update` (binary, launcher, icon). No file of this package exists in the `build/update-1` overlay any more.
- Evidence (container): with a stand-in `orez-shell 0.2.0-1` holding those three files plus 2.0.1 installed, 3.0.2 fails with "trying to overwrite '/usr/bin/orez-update'", 3.0.3 installs.
- RULE for later sessions: check new file names against the overlay of `build/update-1` (the base that is really installed), and note that the base already has its own `orez-update` tool (see `docs/UPDATES_AND_GUARD.md` on that branch) which this package does not replace.
- Also learned: writing a file to the PC right after creating it in the workspace can deliver the previous copy; confirm the size with a directory listing after every delivery.

## 2026-12-04 (later) OREZ 3.0 Glass final: orez-experience 3.0.1-1

Owner decisions after seeing reference pictures made in ChatGPT (kept on the PC in `Videos/VideoStudio/Claude outputs/OREZ/OREZ_3.0_*reference.jpg`; the build must match their standard):
- No top bar. Three separate floating bars along the bottom: left (launcher with ring icon, search, notifications, Control Centre), middle (his own task bar with pinned apps, untouched), right (tray arrow, Wi-Fi, Bluetooth, volume, clock).
- Wi-Fi, Bluetooth and volume open as round glass bubbles (`org.orez.bubble`, mode per instance, data from `orez-status`); the tray's own three icons are moved behind the arrow.
- Ring clock (`org.orez.home`): the arc fills with the minutes; greeting by time of day.
- Glass folders (`org.orez.folder`): one desktop widget per folder, resized with Plasma's own widget handles; shape square, rectangle, circle or free from the right-click menu; when stretched the first apps become big tiles that launch directly; click opens a floating glass window (Plasma dialog, plain window as fallback) with rename, add (picker over all installed apps), remove and "make first"; dropping a .desktop adds it. `orez-folder new` adds a folder. First folders (Tools, Create, Games, Web) are filled from installed apps by `orez-home-data --folders`.
- Removed: `org.orez.tabs`, `orez-tab`, the tile row, Ask Orez.
- Layout script is version 2 (`glass-layout-2.done`); it also removes the top bar of the first 3.0 build if that was applied.
- Theme frames now have pill corners with `hint-*-margin` elements; Glass.qml is painted on a Canvas (sheen, sweep, bright top edge).

- Owner, same day: no folders pre-installed. 3.0.2-1 places none; "New glass folder" is in the right-click menu of the ring clock, the cards and every folder, and in the Control Centre. A custom entry in the menu of the empty desktop itself is not possible without a compiled containment-actions plugin; "Add Widgets" there also lists OREZ Glass Folder.

Status: source implemented, package built, copied to the PC. NOT installed, NOT hardware-tested.

Evidence (workspace container, no Plasma): offscreen renders of every pure QtQuick view (ring clock, folders in six sizes and shapes, opened folder, cards with notices, three bubbles, glyphs) and a full-desktop composition (`OREZ_3.0_final_design_render.png`, bars mocked with the same glass); theme frames assembled with QSvgRenderer; `orez-status`, `orez-home-data --all/--folders/--one` run on sample data; JS parsed; shell syntax checked.

Never run on Plasma, most likely to need a fix: three panels sharing the bottom edge (may stack instead of sitting side by side), `PlasmaCore.Dialog` for the folder window, `Plasmoid.contextualActions`, DropArea on a desktop widget, hiding tray items through `SystrayContainmentId`, standalone notifications widget, popup size of the bubbles, FrameSvg margin hints. No real blur exists behind desktop widgets, so cards and folders use a darker fill than the reference.

## 2026-12-04 OREZ 3.0 Glass: orez-experience 3.0.0-1

Owner request: black-and-white glass UI and icon quality like his reference mock-up, his 12 ink images as the wallpaper set, layout left to the agent; complaint that the bottom bar loses his pinned apps after updates.

Status: source implemented, package built. NOT installed, NOT hardware-tested. The PC bridge refused file staging (device sign-in stale), so the last `orez-report.txt` could not be read and the package is not yet on the PC.

What is in the package (new in 3.0):
- Look: `OREZMono.colors`, Plasma theme `OREZ-Glass` (9-slice SVG frames from `build/gen-glass-theme.py`, blur and contrast hints in `plasmarc`).
- Layout, once only (`/usr/share/orez/glass-layout.js`, mark `~/.config/orez/glass-layout.done`): the existing task bar becomes a centred floating dock and keeps its `launchers` key untouched; a top bar gets launcher, Tabs, tray, clock; Home and Cards widgets are added to the desktop.
- Widgets: `org.orez.home`, `org.orez.cards`, `org.orez.tabs`. The views are plain QtQuick; Plasma-only imports (plasma5support, ksysguard sensors, Kirigami) sit in files loaded with Loader so one missing module does not take the widget down.
- Icon Studio (`/usr/lib/orez/icons.py`, `orez-icons`): builds `~/.local/share/icons/OREZ-Glass` from each app's own installed icon. No brand logo is drawn by the agent.
- Dock Keeper (`orez-dock`, login entry that can be disabled): dated copies of `plasma-org.kde.plasma.desktop-appletsrc`, `history.log`, restore menu.
- Update Centre (`orez-update` + `/usr/lib/orez/update-helper` through pkexec, owner-started only; read-only btrfs snapshot in `/.orez-snapshots`, three kept; no restore tool yet).
- `orez-float` (YouTube embed windows, placed and kept on top by the orezmini KWin script), `orez-claude`, `orez-ask`, `orez-tab`, `orez-open`, `orez-home-data`.
- 12 wallpapers `OREZ-Ink-*` from the owner's images, 1920x1080.

Bar-reset complaint: no script in this repository rewrites the panel; 2.0 only appended two launchers. Root cause NOT found (no PC evidence available). Dock Keeper is mitigation plus evidence: `orez-doctor` now prints the bar history.

Owner changes during the build (same day): Ask Orez bar removed from Home; greeting cycle 05-12 morning, 12-17 afternoon, 17-21 evening, else night; Tasks card became "Today" (`orez-today`: disk space, OREZ update waiting, system updates, restart needed, Creator Mode on, GPU hot or busy, new video in the VideoStudio folder, bar lost pinned apps) plus his own to-dos; Icon Studio now forces every app: launchers whose Icon is a file path or missing are pointed at a generated tile (user files edited in place with `X-OREZ-OldIcon`, system files shadowed by a user copy marked `X-OREZ-Shadow`), all undone by `orez-icons --classic` (tested in a throwaway HOME: apply then classic restores the files).

Evidence (workspace only, container, no Plasma): theme frames assembled with QSvgRenderer (slice bounds exact); icon generator run on 14 sample apps; HomeView and CardsView rendered offscreen with the software backend over the owner's wallpaper; Control Centre and Pulse rendered offscreen; shell scripts `bash -n`; JS parsed with node; dry runs of orez-ask, orez-float, orez-home-data, orez-dock save/list. Renders: `OREZ_3.0_Home_design_render.png`, `OREZ_3.0_glass_icons_test.png` (design renders, not OS screenshots).

Never run on Plasma: the three `main.qml` wrappers, `glass-layout.js` (Plasma scripting API calls: `lengthMode`, `floating`, `new Panel`, `addWidget` with geometry), the theme inside Plasma (blur, edge), the KWin float rule, `plasma-changeicons` lookup, pkexec helper. Expect fixes after the first hardware report.

Next: get the owner to sign in again in the Claude desktop app, copy `OREZ_Update_3.0.deb` to `Videos/VideoStudio/Claude outputs/OREZ/`, read the new report and a screenshot, fix. Not done from the earlier list: restore tool for snapshots, Render Guard, living wallpaper, boot/login identity, fan driver, startup-time investigation, left side strip, Downloads and Devices cards.

## 2026-12-03 version fix: orez-experience 2.0.1-1

- 2.0.0-1 sorted OLDER than the installed 2.0.0-stage5-1 (dpkg --compare-versions), so a graphical installer could refuse it as a downgrade. Version bumped to 2.0.1-1; no content change.
- Evidence: `dpkg --compare-versions 2.0.1-1 gt 2.0.0-stage5-1` true; package rebuilt. Not hardware-verified.

# OREZ OS — Verified Development Handoff

## OREZ Experience 2.0 final (2.0.0-1) — 3 December 2026 (package built; owner asked for one last combined update)

- Combines stages 1–5 and adds: `orez-scene` + `/usr/share/orez/scenes.conf` (create/story/play; user override `~/.config/orez/scenes.conf`), KWin script `orezmini` (Meta+M: active window to a 24%-width always-on-top tile bottom-right, stacking; toggle restores), Scene and "Icons and themes" tiles in the Control Centre, `OREZ Update` launcher (`orez-experience-firstrun --again`) so the look can be applied without logging out.
- Evidence (container): scene lookup dry-run against stub desktop files (found Blender, VideoStudio, Brave; reported Claude missing correctly); `main.js` parses; Control Centre rendered offscreen. NOT verified on hardware: the KWin script on KWin 6.6.7 (API names `workspace.activeWindow`, `frameGeometry`, `minSize`, `clientArea`, `registerShortcut`), kioclient launching, the plasma-apply-* commands, Meta+A / Meta+M / Meta+Ctrl+Backspace registration.
- Deliberately NOT in this package (need on-machine testing or root-level risk): boot/login screen branding, nct6687 fan driver, panel re-layout with centred icons, launcher replacement, Update Centre with snapshots, Time Machine, phone companion, OREZ Play, privacy dashboard/firewall, per-video YouTube pop-out, shrinking apps below their own minimum size.

## OREZ Experience 2.0, stage 5 — 3 December 2026 (package built)

- Hardware evidence (owner's desktop screenshot, 19:50 IST): bottom panel is floating, an OREZ wallpaper (Neon Horizon) is set, the Pulse tray icon and the screenshot launcher are visible. The panel still uses a light Plasma style, the `orez-settings` launcher shows a blank icon (`preferences-system` missing from the active icon theme), and no Control Centre launcher is visible, so stage 4 was probably not installed.
- Stage 5 adds own SVG icons (`orez-control`, `orez-screenshot`, `orez-pulse`, `orez-rescue` in hicolor/scalable/apps), a "Dark look" tile in the Control Centre (`plasma-apply-colorscheme` OREZInk/BreezeDark and `plasma-apply-desktoptheme breeze-dark`, reversible), and a first-run step that applies the dark look and pins the Control Centre. First run no longer changes the wallpaper.
- Evidence (container): icons rendered through QtSvg; Control Centre rendered offscreen. NOT verified on hardware: the plasma-apply-* commands on Plasma 6.6.7, the icon lookup.
- Known issue outside this package: `orez-shell`'s `orez-settings.desktop` uses an icon the active theme lacks.

## OREZ Experience 2.0, stage 4 — 3 December 2026 (package built; stage 3 NOT yet confirmed installed)

- Adds `orez-control` (PySide6 Control Centre: Wi-Fi via nmcli, Bluetooth via bluetoothctl, night light via kwinrc NightColor, Creator Mode = performance power profile + sleep inhibitor + baloo suspended, volume via wpctl, launch tiles for Screenshot, Pulse, Rescue, Settings; shortcut Meta+A; no background process, exits on Close/Esc). First run now also pins `orez-control.desktop`.
- Evidence (container): offscreen render to PNG; Creator Mode on/off exercised (inhibitor process started and stopped). Wi-Fi, Bluetooth, night light and volume commands are NOT exercised anywhere yet.
- The owner's report file was still the 19:19 stage 2 one when this was built, so stage 3 steps (wallpaper, floating panel) remain unverified.

## OREZ Experience 2.0, stage 3 — 3 December 2026 (package built; stage 2 confirmed installed on the owner's PC)

- Hardware evidence for stage 2 (owner's report 19:19 IST and the owner's word "success"): `orez-experience 2.0.0~stage2-1` installed, effective SDDM autologin user none, `orez-pulse` running, wallet fix started. Userspace boot time read 32.7 s against 10.9 s before; cause not investigated.
- Stage 3 adds 15 wallpapers under `/usr/share/wallpapers/OREZ-*` (ten abstract/scenic, five "Shadow Warrior" specials requested by the owner; all generated in ChatGPT on the owner's account, 1536x1024 upscaled to 1920x1280) and an owner-confirmed first-run step that sets the Shadow Warrior wallpaper and `floating=true` on the bottom panel through Plasma scripting. Stage 3 first run does not repeat the wallet fix.
- NOT verified on hardware: the wallpaper script, the panel `floating` property.
- Still to do from the owner's list: bar/launcher/Control Centre redesign, icon customisation, window mini-mode and layouts, YouTube pop-out players, Scenes, Update Centre, Creator Mode, identity pass (boot/login), CPU fan sensor (nct6687), Pulse placement next to the tray.

## OREZ Experience 2.0, stage 2 — 3 December 2026 (package built; stage 1 confirmed installed on the owner's PC)

- Hardware evidence for stage 1 (owner's `orez-report.txt`, 19:08 IST): OREZ OS 0.2, kernel 7.0.0-44, Plasma 6.6.7 Wayland, `orez-experience 2.0.0~stage1-1` and `orez-shell 0.2.0-1` installed, `sysrq=244`, panel script returned 1 and `applications:orez-screenshot.desktop` is in the task manager launchers. Screenshot capture and the rescue shortcut themselves are not yet confirmed by the owner.
- Wallet finding: SDDM `[Autologin]` has a user set (two blocks), `pam_kwallet5.so` lines and `libpam-kwallet5` are present, wallet is `kdewallet.kwl` + `.salt`. Cause of the prompts: automatic login gives PAM no password to unlock the wallet.
- Stage 2 adds: `/etc/sddm.conf.d/zz-orez-login.conf` (autologin off) plus a postinst edit of `/etc/sddm.conf` if it holds `[Autologin]` (backup `/etc/sddm.conf.orez-backup`); `orez-wallet-fix` (owner-confirmed; calls `org.kde.KWallet.changePassword` so the owner sets the wallet password equal to the login password; wallet contents kept); `orez-pulse` (PySide6 tray app: CPU, GPU, memory, VRAM, temperatures, fans, power with green/amber/red bars; polls only while open; autostart toggle and Quit in its menu).
- Sensor facts: GPU via `nvidia-smi` (power is real); CPU temperature via `k10temp`; no motherboard fan sensor is exposed (B550M PRO-VDH WIFI needs an out-of-tree nct6687 driver, not shipped); CPU and whole-PC power are estimates.
- Evidence (container): scripts `bash -n`; sddm.conf rewrite tested on a sample; Pulse rendered offscreen to PNG. NOT verified on hardware: Pulse tray icon and window placement on Wayland, the changePassword dialog, login after autologin is off.

## OREZ Experience 2.0, stage 1 — 3 December 2026 (source implemented, package built, NOT hardware tested)

Owner request (3 Dec 2026): a big desktop update for the running PC: no KDE Wallet prompts, a one-click screenshot button in the bottom bar, a freeze-rescue key, a live system monitor in the tray popup, new wallpapers, icon customisation, better window handling.

- Branch `feature/orez-experience-2.0-stage1`. New package source `packaging/orez-experience/` (separate from `orez-shell`; no file overlap).
- Contents: `orez-screenshot` (+ launcher with Area/Window/Delay actions), `orez-rescue` (user-level; closes the top-memory app of the user, restarts plasmashell if it does not answer; global shortcut Meta+Ctrl+Backspace via `/usr/share/kglobalaccel/`), `/etc/sysctl.d/60-orez-rescue.conf` (`kernel.sysrq=244`, enables Alt+SysRq+F), `orez-doctor` (read-only report to `~/Videos/VideoStudio/Claude outputs/OREZ/orez-report.txt`), a one-time, owner-confirmed first-run prompt that pins the screenshot launcher and writes the report.
- No daemon, no root helper, no network. Removal: uninstall the package.
- Evidence (workspace container only, Ubuntu 24.04, no Plasma): `bash -n` on all scripts; screenshot script exercised against a stub `spectacle` for all four modes; `orez-rescue` closed a 900 MB dummy process; `orez-doctor` produced an 11-section report; `dpkg-deb --build` produced `orez-experience_2.0.0~stage1-1_all.deb` (10 files).
- NOT verified: installation on Kubuntu 26.04, the Spectacle options on the installed version, the kglobalaccel shortcut registration, the Plasma panel script, `kde-spectacle` package name. The owner's PC has no shell bridge in this session; `orez-doctor` exists to close that gap.
- Next: read the owner's `orez-report.txt`; then the wallet fix (depends on the SDDM autologin and PAM facts in the report), the tray system monitor plasmoid (depends on the real ksystemstats sensor ids), bar/launcher/identity work, wallpapers.

## Latest verified checkpoint — 6 November 2026, builder gate and source validation

**No approved installation download.** Normal graphical login still fails after successful authentication. A separate ordinary-owner console diagnostic rendered the real Plasma desktop and native Settings, but that is not a normal login pass. A live-only trace wrapper is committed to identify where the session command exits. No root cause or login fix is claimed.

### Repository and latest CI

- Repository: `RezoxNemesis/OREZ-OS`
- Branch: `feature/orez-live-foundation-20261104`
- Latest branch HEAD: `8d41c9fae3d5a6e4308fea9af6b98c5fd2f92dca` (`Require a provisioned OREZ image builder for full ISO jobs`).
- [PR #1](https://github.com/RezoxNemesis/OREZ-OS/pull/1) remains open, draft and unmerged.
- Latest CI [run 42218868521](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42218868521) on the current branch HEAD completed successfully: source/shell validation, native package build/audit, preview production build, and desktop/mobile browser acceptance all passed. The full ISO job was **skipped** because no dedicated self-hosted `orez-image-builder` runner is registered. Earlier CI [run 42211534711](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42211534711) passed 225 source tests, the 38-path package audit, and 68 desktop/mobile preview tests.
- Evidence artifact `13499580862` is 211,801,054 bytes and expires 20 November 2026. It contains source/package/preview evidence, not a bootable ISO.

### Actual image and login evidence

The existing 5.46 GB development ISO is source commit `56af0a24133985d225ac22c2e85a6f3cb050f483`, SHA-256 `6ca85cf37d48beeb8ac0fd6ffa99e94cc9806949584a970916024ddf30d80ac6`. Its default-menu UEFI boot completed local owner enrollment. SDDM/PAM accepted the owner password, but the selected session command exited 64 and returned to the greeter. Manual startup from an authenticated owner TTY rendered Plasma and Settings. See [the actual run record](evidence/2026-11-06-installer-graphics/qa12-17-vm-result.json).

### Important interpretation

SDDM source review shows its own helper-status enum is 0–5. For a Wayland login, SDDM launches its configured session command and forwards that command's numeric exit code through `HelperApp::sessionFinished`. Thus 64 is the returned code from the Wayland session command chain, not a normal SDDM helper enum status. The exact inner process still needs tracing. See [LOGIN_BLOCKER.md](LOGIN_BLOCKER.md) for pinned source references and trace handling.

The `Failed to write utmpx` message is a known compatibility warning on systems where systemd has disabled legacy utmp support; it is not evidence of the login root cause. Do not create `/run/utmp` or change permissions as a guessed fix.

### Current committed diagnostic

Commit `b979c6b7505670d41cd6342d19e86ebe850e443e` adds `image/live-owner/usr/lib/orez/orez-session-trace`, invoked by the live OREZ Wayland session entry. It calls the exact original Plasma D-Bus wrapper and `startplasma-wayland`, logs a narrowly allowlisted set of non-secret environment facts and the exact returned status, and returns that status unchanged. It does not change PAM, credentials, privilege boundaries, AppArmor, compositor settings or automatic-login policy. Current source regression tests cover the session entry, privacy restrictions and shell syntax.

### Exact next work

1. Rebuild an instrumented ISO with the verified native-app layer, dpkg-owned OREZ layer and current live-owner layer. The legacy manual full-image workflow does not yet prepare these required inputs; do not repeatedly dispatch it expecting them to appear.
2. Boot the new exact ISO from the ordinary default UEFI menu in a disposable, offline, diskless VM with disposable credentials. Inspect the system journal for `wrapper_started`, the child-start marker and `plasma_session_child_exit=N`.
3. If no wrapper marker appears, inspect SDDM's `SessionCommand` and `/etc/sddm/wayland-session` boundary. If it appears, follow the exact child exit and corresponding process evidence. Preserve matched control runs and do not log secrets.
4. Fix only the demonstrated cause, then repeat default-menu UEFI login, keyboard/mouse, launcher, Settings, Dolphin, terminal, logout and second login.
5. Independently complete signed upstream image assembly, installed branding/package verification, Calamares tests on disposable virtual disks, non-target preservation, encryption, update/recovery and source/licensing checks.
6. Keep the installer disabled, PR draft, and public ISO download blocked until all applicable release gates pass. Physical NVIDIA, Secure Boot, Wi-Fi/Bluetooth, suspend/power and performance still require target-hardware tests.

**Next-chat prompt:** “Continue OREZ OS from this handoff. Verify remote HEAD, PR and CI. Commit b979c6b adds a live-only session trace wrapper; source CI passed, but an instrumented ISO has not been built or booted. SDDM forwards the Wayland session command's returned exit code; 64 is not one of the SDDM helper enum statuses. Missing utmpx is a known compatibility warning. Build the instrumented ISO, trace it in a disposable default-UEFI VM, preserve authentication/security, fix only the demonstrated cause, and keep installation/download blocked until all gates pass.”

## Current build and release disposition — verified 6 November 2026

The current workflow deliberately separates a successful source/preview CI run
from a full OS image build. The latest run's source/preview job passed, but its
full-image job was skipped. The only artifact from that run is
[orez-source-and-preview-evidence](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42218868521);
it is a 211,813,704-byte evidence/preview archive, **not an ISO**.

The full-image job now requires a pre-provisioned self-hosted Linux x86-64
runner labelled `orez-image-builder`, at least 80 GiB free workspace, the
documented ISO/SquashFS/QEMU tools, and three independently prepared regular
(non-symlink) inputs: `OREZ_APP_LAYER`, `OREZ_COMPONENT_LAYER`, and
`OREZ_COMPONENT_REPORT`. The workflow re-verifies these inputs through the
canonical builder. No such runner is currently available to this session, and
no free cloud runner with these properties has been provisioned. No paid
compute has been created or authorized.

The previously assembled 5.46 GB development ISO remains the only known
integrated image, SHA-256
`6ca85cf37d48beeb8ac0fd6ffa99e94cc9806949584a970916024ddf30d80ac6`.
It has a known graphical-login failure (PAM accepts the owner, then the session
exits 64); the live-only trace instrumentation has not yet been exercised in a
newly rebuilt ISO. It is not a safe or approved installable download. Do not
publish it, relabel the preview artifact as an ISO, or enable installation.

PR #1 remains draft and unmerged. The installer remains disabled. No physical
SSD, Windows recovery USB, firmware, or real credentials have been accessed.
Release work is **not complete**: the blocking sequence is (1) obtain a
zero-cost compliant builder and prepare verified image layers, (2) build the
instrumented ISO, (3) trace and repair normal SDDM login, (4) repeat full
default-UEFI desktop acceptance, and (5) complete installer, encryption,
update/recovery, security, licensing and target-hardware gates. Keep all
installation/download gates closed until the evidence exists.

## Historical investigation and image notes (preserved)

### What changed and what actually ran

Actual inspection covers 30 pinned Calamares source configurations. An inactive
profile includes the native application and dpkg-owned component layers,
excludes live owner/AppArmor overrides, removes optional network download steps,
defines authenticated local owner creation and preserves explicit disk choice.
Offline APT simulation against 2,301 records removes only eight requested
installer/live packages, with zero additional dependency removals/broken packages;
`cifs-utils` is retained. Maintainer scripts and installation were **not** run.
Branding and installed login-theme integration remain incomplete. See
[INSTALLER_PROFILE.md](INSTALLER_PROFILE.md); installer guard stays active.

Live startup now selects a dedicated OREZ Desktop entry using the native Plasma
launcher, avoiding the inherited pre-desktop Kubuntu Try/Install prompt. No
vendor session deletion, autologin, root bypass or relaxed authentication.
The later `02acdac` source audit correction validates shadow ownership, safe
modes, target-root group membership and non-root readers instead of accepting
mode bits alone. Four additional test methods pass; metadata/ACL/runtime and
complete installed-system security remain separate checks.

Final actual run **qa12-17**, 06:18–07:18 UTC: default menu entry, **no edited
kernel flags**, ordinary-user QEMU, 6 GiB guest RAM, 2 vCPU, TCG, virtio-vga 2D,
offline, diskless and no host devices. Both enrollment entries were concealed;
owner setup completed; OREZ SDDM showed the correct desktop choice. Incorrect
password refused. Correct password accepted at 06:40:33, but the selected
graphical session exited **64 at 06:40:57**, restarting the greeter. Its session
log was empty. This is a startup failure after authentication, not a password
failure or an established generic GPU error. Ordinary console login reached
UID1000, refused passwordless sudo and allowed explicitly authenticated diagnostics.

**Separate diagnostic:** the authenticated ordinary owner launched
`startplasma-wayland` from tty3. After a long software-emulation delay, actual
KWin/Plasma rendered KDE Welcome, the approved wallpaper, desktop icons, panel,
system tray and clock. Clicking Skip closed Welcome. Clicking the taskbar
Settings icon opened real native Quick Settings, with search and device/settings
routes visible. No setting changed and no radio/network function was exercised.
Inherited Kubuntu icons/Welcome/theme choices remain. No normal-login repair,
application workload, performance, lock/unlock/logout/reboot or installer pass.
[Final run scope](evidence/2026-11-06-installer-graphics/qa12-17-vm-result.json).

Retained failures include qa12-02's fail-closed splash timeout, qa12-08's
inherited installer-prompt session, qa12-12's missing temporary helper, qa12-20's
profile-inspector symlink handling, and qa12-17's normal-session failure. A tty
test driver raced getty timeout and partly echoed a **disposable** password into
a new username; OCR missed/timed out on other attempts before input. Preserve
these failures rather than counting them as successful concealed entry. They
do not establish a guest kernel crash. All 212 saved qa12-17 PNGs decode.

The requested parallel review of byallon's concerns produced
[RELIABILITY_AND_CONTROL.md](RELIABILITY_AND_CONTROL.md) and
[qa/RELIABILITY_TEST_CASES.md](qa/RELIABILITY_TEST_CASES.md). These specify update
recovery, explicit privacy/service inventory, driver recovery, measured resources
and frame pacing, dependency-aware removals and discoverable settings. They
distinguish existing source from missing/unverified features; proposed acceptance
cases have not been executed. No zero-telemetry, zero-lag or perfect-security claim.

### Cleanup, limits and exact next actions

All task containers, QEMU processes and private disposable credentials have been
destroyed after collection. Physical SSD, firmware, recovery USB and real owner
credentials were untouched. Local images/evidence remain; retired superseded
images have identity records. The test host has no `/dev/kvm` or `/dev/dri`, a
32 GiB workspace (about 4 GiB free after cleanup), and no enforced Docker resource
limits. It cannot qualify actual NVIDIA/radios or production performance.
Recipes exist in `environment/`; they have not provisioned missing host devices.

1. Verify remote branch/PR/CI and these artifact identities. Read the final
   qa12-17 result before describing the desktop. Do not rerun old diagnostics
   solely to reproduce their counts.
2. Isolate why the exact SDDM-launched wrapper exits 64 while ordinary console
   startup can render Plasma. Read actual package/profile inputs and record
   narrowly scoped wrapper exit markers in a disposable guest; avoid logging
   secrets or broad environment dumps. Inspect the sourced im-config initializer
   and downstream package behavior. [Upstream review](evidence/2026-11-06-installer-graphics/startup-source-review.json)
   and qa12-19/21 do not establish the runtime cause. Preserve authentication,
   sandbox, AppArmor and owner permissions.
3. After a justified fix, build exact new bytes and verify normal boot/sign-in,
   desktop/apps, lock/unlock/logout/reboot with real captures. Prefer a KVM-capable
   host with usable graphics and at least 80 GiB workspace; no emulated FPS claims.
4. Complete installed branding/theme packaging and dependency-preparation CI.
   Activate the prepared installer only inside disposable virtual disks, then
   test explicit disk selection, installation, reboot, encryption/dual-boot
   boundaries, interrupted updates and recovery. Never target the owner's SSD.
5. Finish service/privacy/settings inventory and the reliability contract's
   measurable gates, security baseline and policy checks, licensing/source,
   signed releases and owner-access audit. Physical NVIDIA/Secure Boot/radios/
   power/suspend/performance remain necessary before target-PC readiness.
6. Keep PR draft and installation/public ISO blocked until those applicable
   gates pass. Android consumer emulation and autonomous OREZ AI remain deferred.
   Do not change repository visibility early.

**Next-chat prompt:** “Continue RezoxNemesis/OREZ-OS from docs/AI_HANDOFF.md.
Verify actual remote HEAD, PR and CI first. Image 6ca85cf accepts the owner in
SDDM but exits64; manual ordinary-owner Plasma renders desktop and Settings.
Investigate that startup boundary without security bypasses, then qualify new
bytes in a disposable VM. Preserve every test's screenshots/failures and keep
the installer blocked. Do not claim an OS download or hardware pass prematurely.”

## Shadow audit review fix — 6 November 2026, 06:48 UTC

The parallel reliability review found and corrected a static-audit false pass:
root ownership and target-root group membership now matter in addition to shadow
mode bits. Four additional test methods cover valid and adverse owner/group/mode
cases without requiring host root. All 214 source tests pass in qa12-18 with 12
report PNGs. No installed-system safety or complete ACL/runtime policy claim.
The installer-inspector example now uses its actual positional ISO argument.
Plymouth documentation distinguishes each 20-second control-call timeout from
the separate 120-second process-disappearance wait; runtime code is unchanged.

Current image remains source 56af0a2, SHA256 6ca85cf...0ac6, under qa12-17.
Normal unmodified boot completed hidden owner enrollment and rendered OREZ SDDM
with the dedicated OREZ Desktop choice; incorrect graphical password refused.
After the correct-password attempt, the greeter returned before a usable desktop
was qualified. Owner-console/session diagnostics are ongoing. A diagnostic tty
login timed out while test-driver input arrived: part of the private dummy
credential appeared in a new username field. Preserve this automation failure;
do not generalize the enrollment/SDDM concealment observations to that attempt.
No real credential is used. Destroy the disposable credential/container before
publishing all actual frames. Prompt-observed console retry is ongoing.

The new reliability contract and unexecuted acceptance cases are in
RELIABILITY_AND_CONTROL.md and qa/RELIABILITY_TEST_CASES.md. Finish current run,
collect exact journals and screenshots, publish/verify evidence, refresh CI/PR
and replace this active checkpoint with final verified status. Installer remains
blocked. No physical disk, firmware or Windows recovery USB touched.


## Corrected-image default boot active — 6 November 2026, 06:38 UTC

Last confirmed implementation: 56af0a24133985d225ac22c2e85a6f3cb050f483.
CI 42172398708 passes 210 source tests, 38 package paths and 68 browser-preview
cases; full ISO job skipped. Artifact 13481279320 (211,617,256 bytes), SHA256
49c5c24a2647bdf4266e50d3e89d0c4edefddcf36c3cbe732925f06b92aa0d37.

Corrected ISO: dist/assembly-lab/direct-session/OREZ-OS-0.1-live-amd64.iso,
5,455,347,712 bytes; SHA256
6ca85cf37d48beeb8ac0fd6ffa99e94cc9806949584a970916024ddf30d80ac6.
It records source 56af0a2 and passes exact-base/app/dpkg/owner/media checks.
Still a reconstruction from the recorded development parent, not fresh signed
upstream release qualification. Installer remains disabled. Superseded e9d423a
ISO was hash-verified and retired for space; reports and current artifacts kept.

qa12-08 ended without a usable Plasma desktop. Ordinary tty3 login, sudo
boundary, real greeter, wrong-password rejection and correct owner graphical
authentication were observed. The authenticated session was VT4 (session 7),
running the upstream live wrapper/prompt. After Try, those processes remained
and no Plasma process was observed. Owner terminated only session 7; SDDM
reported helper exits and no new visible greeter was established. No Qt/KWin
service override, security relaxation or root bypass was applied. Its private
dummy credential/container are destroyed; all complete PNGs are copied under
dist/evidence/qa12-08-nosplash-qpaint-uefi/actual-vm, with vm-result.json.

Current new run: orez-qa12-direct-default, evidence qa12-17-direct-session-default-uefi,
output dist/integrated-vm/qa12-direct-default. 6 GiB, 2 vCPU, TCG, 2D, no network,
no writable disk/host device. Normal default menu entry selected; NO edited
boot flags, no orez.verify and no splash override. Started about 06:19 UTC;
3600-second bounded observation. Normal boot reached enrollment with both entries hidden (guest-0875.png),
completed setup and reached actual themed SDDM with OREZ Desktop selected.
A private disposable password exists in the VM container only. Wrong-password
check is active; correct graphical authentication and desktop still pending.
Finish normal login/direct-session checks, preserve failure evidence and destroy
the temporary container/credential. Assembly helper orez-qa12-assembly remains.

User additionally requested parallel work on update failures, unwanted data
collection, drivers, background resource use and hidden settings, prompted by
the byallon screenshot. The delegated source review is complete in docs/RELIABILITY_AND_CONTROL.md
and docs/qa/RELIABILITY_TEST_CASES.md. The parent reviewed and linked these
contracts while continuing the boot test; all proposed cases remain unexecuted. No zero-bug/security/FPS promises.

Next: finish actual default boot, publish/verify complete qa12 screenshot ZIP,
record final run/commit/CI and update draft PR #1. Installation/reboot/recovery,
effective policy, fresh security baseline, source/licensing/signing, owner-access
audit and real hardware remain open. Test host still lacks KVM/render node,
has 32 GiB storage (~2.5 GiB free) and unenforced Docker resource limits.
No qualified OS download. Physical SSD, firmware and Windows USB untouched.

## Direct-session fix in progress — 6 November 2026, 06:06 UTC

Last confirmed implementation 2a419ae2dd901603c17b8e7400f3035e98e23ee0.
CI 42169587389 passes 208 source tests, 38 package paths and 68 browser cases;
full ISO job skipped. Artifact 13480587260, SHA256
6e48549bad73850e322c97b417534b71565b128d606cebe82afd99a696e7ec75.

Current qa12-08 / orez-qa12-nosplash actual 1d68fccb boot: enrollment concealed,
normal tty3 owner login succeeded, UID1000, passwordless sudo refused and
password-authenticated serial diagnostics succeeded. Real OREZ SDDM renders
and rejects an incorrect password. Correct graphical authentication created
owner session 7 on VT4, showing the upstream Kubuntu Try/Install prompt.
The guest is diskless/offline. Try was clicked; desktop result pending. Earlier
tty2 attempts and partial/blank frames remain unqualified, not erased.

Actual source confirms default Kubuntu Live Environment launches the installer
prompt before Plasma. New source selects a dedicated live OREZ Desktop entry
with the native direct Plasma launcher. No vendor session deletion, autologin
or auth relaxation. 210 source tests pass; commit/new-image/CI/default-boot
qualification pending. Inspect actual session/VT before judging graphics.

Continue observation, retain every frame/failure, finish corrected ISO integrity
checks, then test the new boot entry. Do not claim old-image Try results qualify
the new image. Destroy the private test credential/container after collecting
evidence. Update this entry with final source/CI/VM/archive identities. Installer
profile remains inactive; actual disk/reboot/recovery and other release gates
are unchanged. No hardware, owner credentials or recovery USB touched.

## Active preparation checkpoint — 6 November 2026, 05:37 UTC

Last confirmed commit 8fd868f4470c5e52db3175662601661c3868a9f0; branch
feature/orez-live-foundation-20261104; PR #1 open/draft. Prior implementation CI
42164885745 passed; current changes have not yet run on GitHub. Repository public.

Current source adds actual Calamares configuration inspection, a pinned inactive
offline installer profile, dependency-removal simulation and owner-account
static checks. Final simulation against 2,301 records removes only eight exact
installer/live packages; SMB client retained. See INSTALLER_PROFILE.md.

qa12-02 actual UEFI boot failed closed before password entry: Plymouth remained
alive beyond 20 seconds. The wait now allows 120 seconds with visible progress
and cancellation. New ISO 1d68fccb306750e33c9af9f95b1f0c543eb8cabeb312e5725381198235589752
is 5,455,347,712 bytes and passes assembly/media/owner integrity checks. It is
built from 8fd868f-working-tree, not a fresh signed upstream reconstruction.

Current run: container orez-qa12-nosplash, output dist/integrated-vm/qa12-nosplash,
evidence qa12-08-nosplash-qpaint-uefi, 6 GiB/2 CPU/TCG/2D/no disks/network/devices.
Manually set boot=casper orez.verify=1 plymouth.enable=0, removed quiet/splash;
this isolates graphics from cosmetic splash behavior. Does not qualify default
boot or the longer splash wait. It is still booting; do not report a desktop.

Finish this run, preserve all frames and failures, destroy its private dummy
credential/container, publish and verify the qa12 screenshot gallery. Final
source CI/commit/result must supersede this active entry. The assembly helper
orez-qa12-assembly is also present. No physical disks, firmware or real owner
credentials touched. A verified obsolete second ISO was retired for space;
metadata and failure evidence remain. About 2.6 GiB lab storage remains.

Still blocked: usable booted desktop/native workloads, actual install/reboot/
recovery, hardware/Secure Boot, complete effective security policy, fresh signed
base/security updates, redistribution/signing, full pipeline and owner-access
audit. AI autonomous defense/consumer Android deferred. No qualified ISO download.

## Final verified publication — 6 November 2026

**OREZ is not ready for PC installation.** Current implementation commit:
`ccde111404f75a32a7f5cc97274d067c42034556`, branch
`feature/orez-live-foundation-20261104`. PR #1 remains open/draft/unmerged;
main is `fb0661d6cfb8850104d86b3377eef12a7ecd68ed`. The repository remains public.
This final follow-up changes documentation/evidence only and uses `[skip ci]`;
verify actual branch HEAD on resume. No CI result is invented for that follow-up.

Exact implementation CI **42164885745 success**: **187 source tests, 38 package
paths, 68 browser-preview cases**. Full ISO job skipped. CI screenshot artifact
**13477989561**, 211,372,300 bytes, expires 20 November 2026 at 04:54:04 UTC;
SHA256 `97c434ba6e2b8c59c5c7fd265f0ac645544335ded268c2296ad5bdba114e9846`.
https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42164885745

Published screenshot archive commit `564b9298062ff811b3955c976aecf74e90b03a9e`,
branch `downloads/integrated-live-2026-11-06`. Direct download:
https://github.com/RezoxNemesis/OREZ-OS/archive/564b9298062ff811b3955c976aecf74e90b03a9e.zip
**66,988,014 bytes; 355 original unique PNGs, 499 capture references, 26 local
runs, all six failed commands retained.** Actual downloaded ZIP passed every
PNG SHA-256/decoding check. Archive SHA256:
`9bca756be0921250953f710b4dd4a41bf45e85aad208dac19f73d8666af089c2`.
Phone-readable tour:
https://github.com/RezoxNemesis/OREZ-OS/blob/564b9298062ff811b3955c976aecf74e90b03a9e/TOUR.md
The subsequent qa11-27 download check is outside that frozen ZIP; its PNG/result
are in docs/evidence/2026-11-06-integrated-live. CI evidence is separate too.

Current development ISO: **5,455,347,712 bytes**, SHA256
`e9d423a9d2425e292b2091deded5d50a1d9b34d4e58cb1741a883ae21f1ce04c`,
`dist/assembly-lab/splash-wait/OREZ-OS-0.1-live-amd64.iso`. It has integrated
native dependencies, dpkg-owned OREZ files and live owner setup; no public ISO
is released. Original base/parent, app/component layers, package pool and local
build reports remain. The first failed integrated ISO was retired after hashing;
its evidence/metadata remain. The second failed image is retained for audit.

Four real UEFI observations: first two exposed initial dummy enrollment input;
subsequent Plymouth-exit correction concealed both observed entries. Third run
proves console and SDDM/PAM authentication, wrong-password denial, refusal of
passwordless sudo and explicit-password elevation. Plasma started but no usable
desktop. Fourth same-image software-VirGL run proves console owner login; no
usable desktop. QMP/scrot collector timeouts ended those probes through cleanup,
not proved guest crashes. Final capture-only timeout handling has local/CI
regressions but no subsequent full boot. Exact selected guest journal lines and
source-log hash are retained in guest-journal-excerpt.json. A truncated final
PNG is recorded and retained locally, excluded from the decodable image archive.

All four VM containers/private dummy credentials and the assembly helper were
removed after evidence collection. No task VM or server remains running. The
737,968,451-byte VM-tools image/recipe is built locally, not published. No host
security policy, actual owner credential, physical device, NVMe or Windows USB
was touched. Around 4 GiB lab disk remained before final documentation.

**Exact next work:**

1. Read this entry, OWNER_CONTROL.md, IMAGE_APPLICATIONS.md and LIVE_ASSEMBLY.md;
   verify remote branch/PR/CI and local artifact digests before editing.
2. Provision the documented supported lab: KVM access for the test user, supported
   rendering, at least 80 GiB storage and enforced resource limits. Current helper
   explicitly uses TCG; add an opt-in, preflight-verified KVM profile before
   claiming accelerated tests. Do not fake devices or weaken security. Existing
   environment recipes alone cannot supply missing host hardware capabilities.
3. Diagnose graphical startup with a new controlled hypothesis and matched
   upstream comparison. Verify the actual desktop, native Brave sandbox,
   VLC/game workloads, owner lock/logout/reboot and effective sudo/Polkit/network
   controls. Capture actual screens, failures and logs; TCG elapsed time is not
   a performance verdict for the Ryzen/RTX machine.
4. Complete authenticated dependency preparation in the full build pipeline,
   fresh signed-upstream/security-update reconstruction and reproducibility.
   The old full-image workflow still lacks layer inputs; do not rerun blindly.
5. Implement and test actual Calamares installation, owner-chosen account,
   explicit target confirmation, non-target preservation, encryption, reboot,
   failed-update recovery and backup restore on disposable virtual disks.
   Only then qualify the target hardware and finish source/licensing/signing,
   owner-access and production update gates. Keep installer disabled meanwhile.
6. AI permission-controlled integration/automatic-defense work remains incomplete;
   consumer Android emulation is deferred. Do not turn planned features into
   completion claims. Publish an OS download only after the actual release gates.

Reusable next-chat prompt: “Resume RezoxNemesis/OREZ-OS from docs/AI_HANDOFF.md.
Verify actual branch, PR #1 and exact-commit CI first. Current implementation is
ccde111, ISO e9d423a..., screenshot archive 564b9298. Owner login works in scoped
actual VM tests, usable booted desktop and installation remain blocked. Continue
the next verified engineering task without changing owner authorization or
physical disks. Preserve screenshots/failures and update the handoff.”

## Fourth UEFI run complete — 6 November 2026, latest

Last confirmed source checkpoint `7d6b3237eb2f51c8fe4629d7c3b9c3109244ceab`;
CI **42162321776 passes** 185 source tests, 38 package paths and 68 browser
cases. Full ISO job skipped. Artifact 13477342862 (211,351,809 bytes), SHA256
`20a236d4bd7203d1d205a7f75656278f12249487bd2c933c3a85ad11918417c7`.
The following capture-only correction has 187 passing local source tests;
its final commit/CI and screenshot archive are recorded in a follow-up entry.

Fourth run qa11-25 used the same e9d423a... ISO with software-backed VirGL.
Both enrollment entries were concealed in the observed full console redraw;
setup completed and actual tty2 authentication reached the owner shell. Earlier
partial/black captures were inconclusive, not proof of rejected credentials.
No usable graphical desktop or native workload was qualified in this run.
The independent third-run successful SDDM/PAM authentication remains valid.

At 1,627 seconds, scrot timed out and the harness terminated QEMU in cleanup;
qemu.log confirms SIGTERM from Python. This is a collector failure, not a proved
kernel crash. All 74 decodable actual guest PNGs and logs are preserved; the
truncated guest-1627.png remains in the raw run directory, with its failure in
vm-result.json, and is excluded from the downloadable PNG gallery. The harness
now records failed SDL captures, removes their partial output and continues;
a timeout/retry regression and ambiguous-window refusal test pass. This final
collector correction has not been exercised in another boot.

All four diskless/offline test containers and their private random credentials
have been destroyed. No actual owner credentials were used. The only remaining
task container is the offline assembly helper. No target SSD, Windows recovery
USB, physical device or firmware was touched. No VM remains active.

Next: publish and verify the complete current PNG evidence archive; record final
commit/CI and update draft PR #1. Then resume on a host with KVM and a supported
render node to diagnose actual graphical startup, without relaxing AppArmor,
SDDM/PAM, DRM permissions or Brave sandboxing. Once a usable desktop is verified,
exercise native apps, lock/logout/reboot, effective permissions, then implement
and test installation/reboot/recovery on a disposable virtual disk. Retain the
recorded original base; prepare authenticated native layers in the full build
pipeline. Fresh security updates, source/licensing, signing, update/recovery,
owner access review and actual target hardware gates remain open. Recommended
lab storage is at least 80 GiB; this workspace is 32 GiB without KVM or /dev/dri.
Do not publish an installation ISO or infer 6-GiB performance from TCG captures.
Repository remains public; consumer Android emulation remains deferred.

## Actual authentication and software-3D diagnostic — 6 November 2026

Last confirmed implementation `baf7fc32e62181d31789adac903c32da75bd1b95`;
CI **42160542537 succeeds**, 185 source tests, 38 package paths, 68 browser
cases. Full ISO job skipped; artifact **13476298553**, 211,353,187 bytes,
SHA256 `aeed94bbace4a8a3157e8a2b6c164f94064a97a1f63098e7e9bbb9611a1ec851`.

Third actual UEFI run qa11-20 on e9d423a... proves concealed initial/confirmation
passwords, successful UID1000 tty2 login, passwordless sudo denial, repeated
owner-authenticated sudo for serial diagnostics, wrong graphical-password denial
and **successful SDDM/PAM graphical authentication at 04:09:25 UTC**. Plasma
session started. Timed QMP key presses had inserted extra characters; retry with
immediate down/up events produced the expected 20 masked characters and worked.

The actual desktop remained black. Guest logs show absent renderD128, EGL/software
rendering issues and a splash timeout. Some DRM permission errors occur when
switching away from the active VT; they do not authorize weakening security.
A concurrent QMP capture timed out and the harness stopped the VM; this is a
collector failure, not a proved guest crash. All 100 actual frames/logs and the
failure are copied under qa11-20. The offline diskless guest/container and private
dummy credential have been destroyed. Its attached read-only synthetic USB media
was not mounted/played before termination; interrupted package checks do not pass.

The VM helper now handles missed QMP captures without terminating the guest and
supports `--graphics virgl` under private `xvfb-run`. Actual SDL window capture is
independent of QMP input. New 737,968,451-byte tools image d169d643... is built,
not published; 185 source tests still pass in qa11-24. No host device, privilege,
network listener, browser bypass or production authentication policy was changed.

**Current run qa11-25 is in progress:** container `orez-integrated-vm-20261106-v4`,
output `dist/integrated-vm/uefi-v4-virgl`, same ISO e9d423a..., 6 GiB, TCG,
software-backed VirGL. Host llvmpipe confirms Accelerated:no. UEFI/GRUB/splash
frames exist; owner/desktop/app results are pending. Do not infer qualification
from the initialized 3D interface. Finish the run, preserve every frame/failure,
destroy its temporary credential/container, publish the gallery and update this
handoff with the final commit/CI/download identity. No public OS release or
installation is authorized by these checks. Physical SSD/Windows USB untouched.

## Console security correction in progress — 6 November 2026

- Last confirmed implementation commit: `c7698f926434aec0e5506bd70afc0dfc680f7980`.
  Exact-commit CI 42155617155 passes 183 source tests, 38 package paths and
  68 browser cases; full ISO job skipped. Artifact 13474800628.
- Ordering-only image still exposed the first password. Latest source waits for
  the original Plymouth PID/start-time identity to exit, checks the daemon is
  inactive and refuses getpass's visible fallback. No arbitrary process killing.
- Latest ISO SHA `e9d423a9d2425e292b2091deded5d50a1d9b34d4e58cb1741a883ae21f1ce04c`,
  5,455,347,712 bytes, static audit passes. Source regression qa11-22: 185 pass.
- Current third UEFI boot: both enrollment entries hidden, setup completes,
  tty2 login authenticates as UID1000; passwordless sudo refused. Real OREZ SDDM
  appears, with one initial greeter restart logged. Desktop/app checks still
  pending. The second run denied incorrect graphical credentials but had only
  100 seconds of black-frame observation after correct-password submission.
- Active observation: `orez-integrated-vm-20261106-v3`, diskless/offline 6-GiB TCG;
  `dist/integrated-vm/uefi-v3`, evidence qa11-20. Remove the container's private
  dummy credential after stopping and copying all evidence. Never print it.
- Original first integrated ISO was retired after verifying its recorded hash
  to recover storage; its metadata and failed-boot evidence are preserved.
  Original parent, second and third images, app/core layers and package pool
  remain. No physical disk/USB/firmware or real credentials touched.
- Next: finish actual GUI observation and ordinary-owner diagnostics; preserve
  failure evidence, publish the PNG gallery, update PR/handoff with exact final
  commit/CI. Installer/recovery/licensing/signing/update/hardware gates remain.
  Do not offer these images as a qualified installation download.

## Integrated-image implementation in progress — 6 November 2026

Last confirmed starting commit: `6a44b9cfd550fc606d3988aec9fcbb0d7773027a`,
branch `feature/orez-live-foundation-20261104`; PR #1 reverified open/draft,
main `fb0661d6cfb8850104d86b3377eef12a7ecd68ed`. New implementation commit/CI
and final VM/evidence publication will be recorded in a follow-up entry.

- Built real offline dpkg-owned OREZ layer: 38 package files plus database,
  68 verified paths, 2,301 final package records; all old package records intact.
- Built and independently audited a new 5,455,347,712-byte integrated ISO with
  native apps, current owner setup, boot flag/menu fixes and media checksums.
  First image SHA `82f5b470426776e1443755aba03de9b092c1a58619efc6d1181a5b882a4c56eb`.
- First UEFI boot reached owner enrollment, authenticated tty2 login as UID1000,
  passwordless sudo refusal, active SDDM and the actual OREZ login screen with
  a desktop session. **First password entry was echoed**, so acceptance FAILS;
  confirmation was hidden. No actual owner password was used. Diskless guest
  stopped and its ephemeral credential file/container destroyed.
- Corrected console startup ordering and rejected getpass's visible-input
  fallback. Corrected ISO SHA
  `4425b475c5f2081e7ce0b06b73b002825d27214475eb78a1d92489cb61eff72d`, same size;
  source tests 183 pass, static ISO audit passes. Fresh UEFI run still in progress
  at this commit. Do not infer a no-echo runtime pass from source tests.
- Build scripts now require native app and dpkg-owned layers; old manual full
  GitHub job does not yet provision those inputs. It fails early instead of
  producing an obsolete incomplete image. No full CI build was dispatched.
- New 304.3 MB normal-user QEMU/OVMF helper is built locally, not published.
  Removed only recreated staging roots/gallery copies and the unused 4.17 GB
  desktop QA image/cache, after retaining its ID and recipe; screenshots and
  original ISO/app/package inputs remain. Actual 32 GiB storage remains tight.
- No target SSD, Windows USB, firmware or real credentials touched. Installer
  remains disabled; AI unavailable; Android deferred; repository public.
- Continue from the fresh VM result, investigate/fix any remaining enrollment
  or graphical authentication issue, then test native workloads and disposable
  installation/recovery. See LIVE_ASSEMBLY.md for exact commands/hashes. Finish
  source/licence/security-update/signing gates before offering an OS download.


### Verified publication and CI — latest, 6 November 2026

- Implementation commit **f3e88c0c56485830d82f9ad09a69b7047a5cf197** pushed to
  `feature/orez-live-foundation-20261104`. PR #1 stays draft/open/unmerged.
- Exact-commit CI **42149300734 success**: source/package/browser checks pass;
  full ISO job skipped. CI evidence artifact **13471862095**, 211,203,943 bytes,
  is separate from the local tour archive. No additional full ISO run triggered.
- Published orphan archive commit **8fabdcc81cb4e67aa98c6925a9ad8829c3d4ac1f**,
  branch `downloads/experience-tour-2026-11-06`. Direct ZIP:
  https://github.com/RezoxNemesis/OREZ-OS/archive/8fabdcc81cb4e67aa98c6925a9ad8829c3d4ac1f.zip
  **105,851,922 bytes**, SHA-256
  `e689e22ff11e1ef2921a01d75e82ae2234d7a15740b7e1d111db12050cbcf4c2`.
  245 original PNGs, 296 references, 19 runs, all 11 failures; 29 guided screens,
  45 proposed ideas. Every PNG hash verified from the actual downloaded GitHub
  ZIP. Run qa10-20 is the subsequent checksum check, with its own report PNG in
  `docs/evidence/2026-11-06-experience-tour/download-verification.png`; it is
  separate from the frozen ZIP. CI captures are also separate, in its artifact.
- Direct phone-readable GitHub tour:
  https://github.com/RezoxNemesis/OREZ-OS/blob/8fabdcc81cb4e67aa98c6925a9ad8829c3d4ac1f/TOUR.md
  Or extract ZIP and open index.html. No OS/ISO download is implied.
- Removed only the task container `orez-tour-20261106` after evidence copies;
  stopped the task-local gallery server. About 13 GiB free. Original ISO,
  app-layer SquashFS, package pool and current .deb retained. No physical disk,
  Windows USB, firmware, real account or host security policy touched.
- This follow-up is documentation/evidence only; the self-identifying final
  handoff commit uses [skip ci]. Verify actual branch HEAD on resume. The CI
  claim above applies to f3e88c0, not to an invented run on the follow-up commit.

## Latest experience-tour session — 6 November 2026

Implementation and draft PR remain unfinished as an OS release. This session
adds a practical 29-screen tour, 45 future proposals, reproducible native tour
fixtures and first-boot/account/storage documentation; no full ISO was rebuilt.
Before this session the confirmed branch HEAD was
`4c7f5825d992b055ed9963c57079afcc8f120353`, branch
`feature/orez-live-foundation-20261104`, PR #1 open/draft/unmerged; main remained
`fb0661d6cfb8850104d86b3377eef12a7ecd68ed`. Prior successful CI 42140670101
covered f6c3df71d742d151e796808f60b87a2874830d79. New commit/CI/download details
will be recorded in the follow-up below after publication is verified.

Latest owner decisions: official native Linux Brave; YouTube optional; prioritize
consented scrcpy phone mirroring, separately from KDE Connect. An owner needs no
existing OREZ/Google/Microsoft account: installation/first setup must create a
local username/password before normal sign-in. Login never registers arbitrary
credentials. SDDM's test-mode “No desktop session found” is a session-startup
limitation, not missing online registration. Full installation/account creation/
authentication/desktop startup remains unqualified.

Verified this session: 31 final scoped native scenarios pass, Brave BLOCKED;
172 source tests pass. Native scope: Plasma themes/search, Dolphin copy/rename/
Trash/Undo/tabs/split, workspaces, controlled panel restart, Settings network/
Bluetooth/search/dummy password, Calendar/Reuz, Store, VLC controls/fullscreen,
SDDM rendering/installer refusal/empty Connect UI, fullscreen SuperTux movement.
All 11 failed automation attempts are retained. See
`docs/evidence/2026-11-06-experience-tour/README.md` for exact scope and counts.
Welcome document and tour gallery separately pass desktop/phone rendering;
these are not native Brave, boot or phone-mirroring tests.

Artifacts: a 29-stop guided tour and all 245 original PNGs (296 references,
19 new local runs plus one explicitly historical VM boot frame), with 45 proposed
ideas. Full gallery/download publication pending the next verified entry.
No new native package version, image application layer or full ISO was produced.
CI rebuilt the unchanged component package as part of normal verification.
The retained old 5,073,338,368-byte ISO and separate 383,488,000-byte app layer
are unchanged. Installed disk footprint remains unmeasured; 25–35 GB is only a
provisional planning budget, not a minimum certification or actual install size.

Next implementation priority remains exact-base application-layer integration,
current owner-initrd/payload packaging and verified UEFI/live boot, followed by
safe disposable-VM installation/reboot/recovery. Do not distribute the old ISO.
Do not infer NVIDIA, Secure Boot, radios, phone/audio/USB or 6-GiB performance
from the software-rendered test container. OREZ AI remains disabled, Android
consumer emulation deferred, signed production updates/recovery unfinished.
Keep repository public until all actual PC-readiness gates pass.

## Latest image application checkpoint — 6 November 2026

- Last confirmed implementation/CI fix **`f6c3df71d742d151e796808f60b87a2874830d79`**,
  with the application-layer implementation at `28320e7b478e054cad740759139a37a8ba6df948`,
  branch `feature/orez-live-foundation-20261104`, PR #1 draft/open/unmerged.
  Main remains `fb0661d6cfb8850104d86b3377eef12a7ecd68ed`. A subsequent docs/evidence
  checkpoint uses `[skip ci]`; verify actual HEAD and PR before modifying source.
- Binding owner scope remains **first PC boot/install/login/desktop**, native
  Brave/VLC/Linux games, explicitly authorized web YouTube, Calendar/Reuz,
  themes, permission-controlled AI and connectivity/security. Android/Play/
  presets are deferred. Repository stays public until all PC-readiness gates
  pass. No release, installation or visibility change is approved by these tests.
- First implementation [CI 42138946808](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42138946808)
  is **CANCELLED by its 12-minute timeout**, despite all steps completing. Decoded
  job 127634073656 confirms **172 source tests, 38 package paths, preview build
  and 68 browser cases passed**; artifact 13467901830 uploaded. This is not an
  overall green run. Slow Azure HTTP font downloads took over eight minutes.
  Follow-up uses an 18-minute bounded limit and a conditional HTTPS preference
  for conventional Ubuntu source files. The actual hosted runner used an
  indirect mirror list and still fetched from Azure HTTP; do not attribute its
  faster run to that conditional rewrite. APT signature validation stayed on;
  [follow-up CI 42140670101](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42140670101)
  is **SUCCESS** on `f6c3df7`. Decoded job 127639908888 verifies the same **172
  source tests, 38 package paths and 68 browser cases**, with full ISO skipped.
  No TLS/signature/proxy/security bypass. Final artifact **13468381144**:
  **211,196,535 bytes**, GitHub SHA-256
  `0e1fd5ac698146f2b8d563909d0ac953aac22e76ba06b0017fa892b5c0055583`,
  expires **20 November 2026 01:01 UTC**. Logs/metadata verified; CI ZIP not
  independently downloaded. Its screenshots are separate from the local gallery.
- Added real image package pipeline: reviewed desktop profile, signed APT
  dependency resolution against the actual ISO's 2,283-package inventory,
  scoped Brave repository/key pins, exact offline dpkg installation, filesystem
  policy audit and additive SquashFS packing with independent extraction.
  Actual result: **17 additions, zero existing upgrades/removals, 2,300 installed
  packages**. Downloads **342,396,222 bytes**, authenticated with `_apt` sandbox
  retained in final qa9-10. Base security-update qualification is still separate.
- Native versions: Brave **1.99.55**, VLC **3.0.23-1**, SuperTux **0.6.3-5**,
  PySide6 **6.10.2-6ubuntu1**. These now exist in the staged actual base, not only
  in the unrelated QA container. NetworkManager/Plasma-NM/BlueZ/Bluedevil/OBEX/
  KDE Connect were already present. Hardware behavior remains untested.
- Retained **experimental app layer**, `dist/image-lab/app-layer-packed/orez-apps.squashfs`:
  **383,488,000 bytes**, SHA-256
  `22e04836b2e2d0570f248f42306e0a86654202fd5f37561b0d6a0e9d8fbdfd51`.
  **5,624 paths** match after independent extraction, including data, numeric
  owner/group, modes, symlink targets and xattrs. All seven original capability
  paths remain outside the delta, including ancestors. Do not ship the temporary
  root: source runtime trees/xattrs were omitted only for build staging.
- This app transaction changes no accounts, boot files, sudo/PAM/Polkit or service
  policies. Brave management is unconfigured, no management group/key/set-ID
  binary, and its cron script immediately exits. The official Chromium sandbox
  helper remains root-owned **4755** and is explicitly reviewed, not a vendor
  login. AppArmor profile loading and browser sandbox enforcement were **not**
  qualified in the chroot. Signed publisher code still requires trust.
- Four final actual-base component scenarios pass (qa9-21): exact native binary
  version strings; Calendar SQLite save/reopen; Reuz timezone/format and Paper/
  Ink rendering; countdown pause/resume/completion and close. Six real **Qt
  offscreen** PNGs, ordinary UID 1500, sources/palettes under `/run`. Not Plasma,
  physical input, full OREZ package preinstallation, video, browsing or gameplay.
  SuperTux uses documented explicit data path; Brave direct executable version
  check does not qualify its shell wrapper or sandbox.
- Final local source suite: **172 tests pass**. Final policy/retention checks
  pass. Failed attempts and warning-limited downloads remain documented; see
  `docs/evidence/2026-11-06-image-apps/` and [IMAGE_APPLICATIONS.md](IMAGE_APPLICATIONS.md).
  Seventeen binary-control source identities/copyright metadata recorded;
  source archives, complete SBOM and licence/redistribution review remain open.
- **99 original PNGs / 102 capture references / 25 local attempts**, all six
  failed attempts retained. Direct GitHub ZIP verified against every image hash:
  https://github.com/RezoxNemesis/OREZ-OS/archive/d0dd6db403d2b62b5c6ff067dcab8636563ebb5d.zip
  Orphan branch `downloads/screenshots-2026-11-06-image-apps`; ZIP
  **14,296,078 bytes**, SHA
  `d3ef387fd42ed7c57c91c923899b394bc9a9fa5cba3de3704ee9d61479e7ac82`.
  Extract/open index.html; actual Qt offscreen captures and test reports are
  labeled separately. CI captures are separate in the workflow artifact.
  Local complete ZIP `dist/OREZ-image-apps-screenshots.zip`: 14,450,056 bytes,
  SHA `5895bf7f59de11e2b8a3407666bd1ff260295d2ec1d7383835c69fee60382b26`.
- Built reusable **239,706,361-byte** `orez-image-tools:20261105`, image ID
  `sha256:e3e83bc9229c3a52afff4df5a701b1ff5ace3c0df14ffdb17c68bfa495378508`.
  The recipe is in `environment/orez-image-tools.Dockerfile`. No environment or
  image publication. Existing desktop QA image unchanged; host still lacks
  KVM/render access, working browser namespaces and enforced cgroup limits.
- **No new full ISO.** The app layer is not yet consumed by `build/build-live.sh`.
  Retained original ISO: `dist/vm-candidate/OREZ-OS-0.1-live-amd64.iso`,
  **5,073,338,368 bytes**, SHA
  `8ec11599942f871759d7a2950b26430c8cb51a35d068283d09f348c2771e40e9`.
  It predates owner hardening and must not be distributed/installed. The
  superseded 5,070,782,464-byte cache-only derivative was hash-verified and
  removed to recover space; its checksum/evidence remain. Older statements below
  that both large ISOs are retained are historical and superseded.
- Expanded `app-root-v2`, `apps-installed-v2/layer` and packed `roundtrip` were
  removed only after re-verification; about **13 GiB free**. The authenticated
  `dist/image-lab/app-packages-v4` pool, original metadata/keys, exact before/
  after inventories, stage marker and packed artifact/report remain. Both
  task containers removed. Previous owner-initrd and orez-shell 0.1.0-4 artifact
  also remain. No physical disk, Windows USB, firmware or host policy changed.

Exact next actions:
1. Read IMAGE_APPLICATIONS.md and FIRST_PC_RELEASE.md; verify actual branch/CI,
   retained artifact hashes and free space. Do not reuse removed chroot paths.
2. Bind the authenticated app layer to the exact upstream base filesystem in
   the production builder. Verify actual casper layer ordering, package/status
   manifests, media checksums and current schema-3 owner-initrd/live payload.
   Ensure the OREZ install payload is truly dpkg-owned. Do not trust arbitrary
   externally supplied JSON manifests as their own authentication.
3. Build a combined candidate on an adequately provisioned host, preserving the
   installer guard. On supported KVM/render/browser-sandbox/cgroup infrastructure,
   test offline UEFI → enrollment → SDDM → authenticated Plasma, wrong-password
   denial, lock/unlock, sudo/Polkit and exact-image native applications.
4. Complete disposable-disk installer/reboot/encryption, non-target preservation,
   rollback and independent restore. Then physical MSI/RTX/Secure Boot/Realme,
   Wi-Fi/Bluetooth/audio/USB and actual enforced 6/16 GiB workloads.
5. Complete visible AI/security/update controls, source/licence records, signed
   releases and repository-access audit before public ISO delivery and the
   owner's requested eventual private visibility. AI remains NOT ENABLED;
   autonomous protection and signed production updates remain unfinished.


## Latest first-PC release checkpoint — 5 November 2026

- Last confirmed implementation **`214955046c4cd2b5dacba38510bc29d0332996b6`**,
  branch `feature/orez-live-foundation-20261104`, PR #1 draft/open/unmerged.
  Main remains `fb0661d6cfb8850104d86b3377eef12a7ecd68ed`. This subsequent
  evidence/documentation checkpoint uses `[skip ci]`; verify actual HEAD.
- **Binding owner scope:** finish proper PC boot/install/login/desktop first,
  native Brave/VLC/Linux games, explicitly permitted **web YouTube**, OREZ
  themes, Calendar, Reuz, AI permissions and connectivity/security. Android
  emulation/Play/presets move to a later upgrade. This supersedes older
  Android-first/web-YouTube-prohibited statements below for the first PC release.
  Keep the repository public until PC-readiness passes; Android is not that gate.
- Exact implementation [CI 42085583005](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42085583005)
  **SUCCESS**; decoded job 127449663492 verifies **148 source tests, 38 package
  paths, preview build and 68 browser cases**. Full ISO job skipped. Artifact
  13443551005: 210,978,044 bytes, GitHub SHA-256
  `2731ad5286e36ab87f35993c60e3a66f9269de399677a4d8439506b801c3e480`,
  expires **19 November 2026 18:38 UTC**. Metadata/logs verified; CI artifact ZIP
  not independently downloaded. CI screenshots are separate from local gallery.
- New **live-only** owner enrollment, SDDM theme and removal of inherited blank
  credentials, passwordless sudo, wildcard Polkit and autologin. Root stays
  locked. No CLI/environment bypass. No live root helper in the normal package.
  The helper requires a local console, trusted root-owned state and nonpersistent
  casper boot. Normal package installation does not alter host accounts/policy.
- Actual pinned initrd patch/reversibility and independent extraction pass:
  **92,512,905 bytes**, SHA-256
  `72c70f424fb7f3f006e07949d3af08c1b4c91fa130ef58f5bc8e8cc25eb01de7`.
  Early microcode archives unchanged. Five real isolated PAM/sudo/account
  scenarios pass; test fixture substitutes only the live-boot predicate. No
  complete boot/service ordering, SDDM authentication, lock screen or Polkit
  dialog qualification. New small live-SquashFS byte/ownership/mode audit passes.
- Native Calendar/Reuz and Paper/Ink palette refresh: **eight final UI scenarios
  pass**. Calendar is local all-day events/export; Reuz is clock/countdown/laps,
  with active-close consent. No cloud sync, wake/background alarm or MCP service.
  Unsaved Calendar editor text is not a persisted draft. Reuz reference verified
  at `becce2284e270085a7a42ae805ca53f01d218649`; its repository was not modified.
- SDDM test mode renders actual masked input and now correctly blocks a missing
  session. The host has no `/dev/dri`; SDDM therefore hides Wayland sessions even
  with `plasma-session-wayland` installed. Do not fake render devices, interpret
  a theme image as authentication, or count this as full ISO login.
- Component **orez-shell 0.1.0-4**, **285,088 bytes**, SHA-256
  `103c135afaaf6ef8cfdf3ef045c3d533e52e393f61026cb6e2f1c32d47c37863`.
  Actual 0.1.0-3→0.1.0-4 offline upgrade preserves dummy user data/preferences,
  denies non-admin installation and passes repeat-install checks. Signed
  production updates and whole-system recovery remain incomplete.
- **86 original PNGs / 118 capture references / 22 local attempts**, all nine
  failures retained. Public download verified against every PNG hash:
  https://github.com/RezoxNemesis/OREZ-OS/archive/19ae111fde8f63c506401860cb213286e4d80e7f.zip
  Orphan branch `downloads/screenshots-2026-11-05-owner-login`; GitHub ZIP
  **18,791,189 bytes**, SHA-256
  `cd4143fa7c9b1dd2554afc892e4b931f8646a59c5314288e8acabf728efb88d3`.
  Extract and open index.html. Actual native/test-mode windows and report
  screenshots are labeled separately. No full ISO/hardware images claimed.
  Local complete bundle: `dist/OREZ-owner-login-screenshots.zip`, 18,534,107
  bytes, SHA `4bd0672dad584093408763c28130c645e78a294c9d2eab19c59c3adb2b6839d5`.
- Evidence: [FIRST_PC_RELEASE.md](FIRST_PC_RELEASE.md) and
  `docs/evidence/2026-11-05-owner-login/`. Failed attempts: lab timeout, modern
  extraction layout, copied ownership/modes, compression deadline, unreadable
  test script, two real hot-palette failures (fixed), and upgrade fixture state.
  Final relevant checks pass; graphics/browser/full-system gates remain blocked.
- **No new full ISO.** Both retained older ~5.07 GB artifacts predate these
  changes and retain the old authentication policy. Do not distribute/install
  them. The builder still needs the new app dependency layer (Qt, native Brave,
  VLC/game); QA-container packages are not ISO preinstallation.
- Task-owned `orez-owner-lab-20261105` removed after retaining evidence; 9.5 GiB
  workspace space recovered/available. Retained dependency image unchanged.
  New publishable recipe adds QtWidgets/QtTest, SDDM, Wayland session, Plymouth
  and initramfs tools. These packages alone cannot grant KVM/render access,
  browser namespaces, cgroup enforcement or the recommended 80 GiB workspace.
  No environment/image publication, physical disk or host security change.
- AI still **NOT ENABLED**; no public OREZ AI source repo identified. Automatic
  malware detection, signed update service, installer/recovery, target hardware
  and performance qualification remain unfinished. No zero-lag/no-hack claim.

Exact next actions:
1. Publish/provision `environment/orez-qa.Dockerfile` on a supported host with
   actual KVM/render/browser sandbox, enforced resource limits and adequate disk.
   Read FIRST_PC_RELEASE.md before changing old automatic-login test harnesses.
2. Build the dependency-complete candidate. Verify schema-3 initrd, live-owner
   payload root ownership, ordinary-package exclusion, licences and SBOM.
3. Qualify offline UEFI → console enrollment → SDDM → authenticated Plasma,
   wrong-password denial, lock/unlock, sudo/Polkit and session restart. Do not
   blindly repeat known black CPU-only VM cases or disable browser security.
4. Finish disposable-disk Calamares/dpkg integration, explicit owner/disk setup,
   encryption, non-target preservation, reboot, rollback and independent restore.
5. Integrate visible permission-controlled AI/security/update controls; then
   actual MSI/RTX/Realme and enforced 6/16 GiB workloads. Complete signing and
   access audit before ISO publication and requested private visibility change.

The installer guard, draft PR, NVMe and Windows recovery USB remain intact.

## Latest verified Store and native input work — 5 November 2026

- Last confirmed implementation **`7fafddf4764528278e6c095e2e52a0c44c5f109d`**,
  branch `feature/orez-live-foundation-20261104`, PR #1 draft/open/unmerged.
  Main remains `fb0661d6cfb8850104d86b3377eef12a7ecd68ed`. This following
  documentation/evidence checkpoint uses `[skip ci]`; verify actual HEAD.
  Repository remains public until all PC-readiness gates pass.
- **User correction is binding:** actual Android YouTube/Instagram/games,
  never web shortcuts. Prefer official Linux desktop versions unchanged (Brave,
  Chrome, VLC, SuperTux). Require actual app screenshots and keyboard/mouse
  functionality; catalog cards do not establish it. BlueStacks/Free Fire is the
  latest experience reference. BlueStacks uses preset input translation. An
  clarification is now answered: **automatic presets; no manual setup**. This
  supersedes the earlier no-mapping interpretation for Android games. Native
  Linux controls stay unchanged. Preset engine/profiles remain unimplemented.
- Implemented normal-user native PySide6 Store: ten-entry shared validated
  catalog, search/filter, native installed-library detection and fixed-binary
  launch, explicit publisher-info/runtime acknowledgments, private local logs.
  Six Android entries visibly remain pending; no browser fallback, APK mirrors,
  payment automation, privileged helper, autostart or remote daemon.
- Added gated development SDK app adapter: reviewed aliases, owned emulator/AVD
  validation, private loopback ADB port 5038 and emulator-5556, package-specific
  status/launcher/Play-page/settings intents. Source tests are controlled mocks.
  Actual CLI refuses YouTube with no consumer provider/no owned guest. No SDK
  terms accepted, guest installed, Google sign-in or Android apps run this turn.
- Exact implementation [CI 42067954280](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42067954280)
  **passed**: decoded job 127387318281 verifies **119 source tests, 28 payload
  paths, preview build and 68 browser cases**. Full ISO job skipped. Artifact
  13434794412: 210,517,939 bytes, GitHub SHA-256
  `bda9b7e8ec65e107b723e6ade0ab9cbf3a288225c851480863e19fe08dd88934`,
  expires **19 November 2026 16:49:19 UTC**. Logs/metadata verified; artifact ZIP
  not independently downloaded. Its CI screenshots are separate from local ZIP.
- Final native container tests: nine Store scenarios pass. Real native VLC
  3.0.23-1 plays a generated local video, accepts default Space pause/resume,
  actual mouse-menu Pause, F fullscreen and Ctrl+Q. No key mapper. Actual
  native Brave 1.98.63 is **blocked by sandbox namespace permissions**; its
  wrapper's exit zero does not establish a working browser. No bypass applied.
- Final component package **orez-shell 0.1.0-3**, **278,796 bytes**, SHA-256
  `5613fe2cd8a235183697274ffd0d69acdccc40052166f7f056cb40a09f17b0bd`.
  Actual offline 0.1.0-2→0.1.0-3 upgrade preserves dummy project/preferences/
  Android settings, denies ordinary-user dpkg, passes installed-file verification.
  GUI depends on `python3-pyside6.qtwidgets`; QA also requires QtTest. Dynamic
  upstream Qt/PySide licence obligations are documented, not waived.
- **232 downloadable original PNGs / 1,000 capture references / 20 local attempts**:
  https://github.com/RezoxNemesis/OREZ-OS/archive/adf0e375b95a18e16813c57046a443ac25dc0952.zip
  Orphan branch `downloads/screenshots-2026-11-05-store`; public ZIP downloaded,
  **83,148,334 bytes**, SHA `8876aad72144cf8838cf3d0ba21e2e8e9be74f53be3b258f5b73f82028ce1cdc`,
  every PNG hash matched. Four failed attempts retained. Runs 01–10 include
  superseded web proposal; 11–14 actual Android direction; 15 onward prefer
  unchanged native Linux browsers. Read captions before interpreting screenshots.
  Public gallery includes no raw logs or credentials. Local complete bundle:
  `dist/OREZ-store-development-screenshots.zip`, 82,952,924 bytes, SHA
  `597dbf1b0638e84a6e7abf0575492290c916f0d5c04ef39562c57cff77524241`.
- Ledger: [STORE_QA.md](STORE_QA.md), [OREZ_STORE.md](OREZ_STORE.md), and
  `docs/evidence/2026-11-05-store/`. Failures: unreadable fixture, APT same-version
  reinstall, wrong VLC popup assertion, minimized-image documentation exclusion.
  Corrected checks pass; Brave/Android environment blockers remain separate.
- **No new ISO.** Retained ISOs still predate Store; pinned base lacks PySide6.
  File-path collision pass uses the same 28 paths but earlier content. Live
  authentication issues (blank password, NOPASSWD ALL, wildcard Polkit), visible
  ISO desktop, Calamares/recovery, hardware and consumer Android remain release
  blockers. No installation approval, PC/admin policy, SSD, USB or firmware change.
- QA recipe updated, but no image published. Temporary Store lab removed after
  preserving evidence; about 9.9 GiB free. No KVM, physical GPU, enforced Docker
  RAM ceilings or functioning Brave sandbox namespaces available in this host.

Exact next actions:
1. Verify HEAD/PR/exact implementation CI and read STORE_QA/OREZ_STORE. Keep prior
   ISO identity and auth findings below; never infer Store exists in the ISO.
2. Implement the approved automatic presets after the real guest is available:
   visible/reversible controls, tested app-version matching and focus-loss/stop
   release. No manual setup required, global input injection, hidden hooks,
   macros or anti-cheat bypass. See the concrete OREZ_STORE input specification.
3. Obtain a supported KVM/graphics/sandbox QA host using the updated environment
   recipe. Select/review a maintained consumer Android provider and Google Play
   licensing path; the SDK provider remains development/testing only.
4. Actually boot the guest, qualify isolation and per-app launch/install/update/
   removal/input; capture real YouTube/free-casual-game windows. Do not substitute
   browser pages. Native Linux apps need actual sandboxed browsing/input checks.
5. Provision signed PySide6 dependencies in live/installed roots, implement
   reviewed local owner authentication, obtain interactive ISO desktop proof,
   then qualify disabled installer only on disposable virtual disks. Retain all
   NVIDIA/Secure Boot/network/6–16 GiB/performance/hardware gates.

Next-chat prompt: "Continue RezoxNemesis/OREZ-OS. Read AGENTS.md, the newest
AI_HANDOFF, OREZ_STORE.md and STORE_QA.md; verify branch/PR/CI and artifacts.
Real Android apps are required, with official Linux versions preferred unchanged.
Android games should use automatic visible presets with no manual setup.
Do not claim a working emulator, app download, hardware result or ready ISO from
catalog/source tests. Preserve owner-only administration and all disks. Capture
actual screenshots and retain failures. Continue the exact next unresolved gate."

---

## Latest verified offline-startup work — 5 November 2026

- Last confirmed implementation: **`d01cc72f3b8fda4889144e823f1b0710fd5a7b71`**,
  branch `feature/orez-live-foundation-20261104`, PR #1 draft/open/unmerged.
  Main remains `fb0661d6cfb8850104d86b3377eef12a7ecd68ed`. This subsequent
  checkpoint changes documentation/evidence only with `[skip ci]`; verify HEAD.
  Repository remains public until all owner-requested PC-readiness gates pass.
- Exact implementation [CI 42052822272](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42052822272)
  **passed**. Decoded job `127333161464` verifies **100 source tests**, the
  **23-path package audit** at unchanged component version 0.1.0-2, preview
  production build and **60 browser tests**. Full ISO CI job skipped. Artifact
  [13427758567](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42052822272/artifacts/13427758567)
  is 201,246,564 bytes; GitHub SHA-256
  `7c113712736ea46a2f71a6343a327b71eecea7e9b8f6a4d135ca2e8557a88e78`,
  expires **19 November 2026, 15:17:09 UTC**. Metadata/logs verified; the CI ZIP
  was not independently downloaded. Its browser screenshots are separate.
- **New downloadable PNG evidence: 55 original images / 133 captures / 18 local
  attempts, including all six failed checks:**
  https://github.com/RezoxNemesis/OREZ-OS/archive/9617f39aa6887f5790e5c14118141c4768ef9734.zip
  Orphan branch `downloads/screenshots-2026-11-05-offline-boot`. The public ZIP
  was downloaded (7,167,733 bytes); all 55 PNG hashes match the local bundle.
  Repeated identical frames are stored once, with every capture mapped in the
  manifest. Reports and actual VM frames are labelled. Raw logs/fixture scripts
  remain local. Delivery verification: `docs/evidence/2026-11-05-offline-boot/github-download.json`.
- **Fixed actual offline boot cause:** the original initrd hook removed source
  fragments but left legacy Internet `sources.list` active. The GPL-derived
  replacement selects only `cdrom.sources`, retains signatures and normal repo
  files, and bounds optional cache work to 90s + 5s grace. A rootless fixture
  using the actual ISO's embedded one-time public signing key passes genuine
  local APT index verification. The first fixture's wrong key correctly failed.
- **Pinned initrd transformation verified:** preserve the first 67,781,012 bytes
  (three early archives/microcode), replace exactly one hook in the final CPIO,
  recompress with zstd. Restoring the original hook must reconstruct the pinned
  archive hash. Independent `unmkinitramfs` extraction passes. Earlier appended
  CPIO experiments failed standard extraction and were rejected/preserved.
  GPL notices, original hook and COPYING are in `third_party/casper/`.
- Canonical builder and static checker now enforce that patch and refresh/check
  four legacy media-error checksums. MD5 is only casper's corruption-detection
  format; authenticated upstream SHA-256 and output SHA-256 remain required.
- **New locally tested derivative ISO retained:**
  `dist/vm-candidate/OREZ-OS-0.1-offline-cache-amd64.iso`, **5,070,782,464 bytes**
  (5.071 GB / 4.723 GiB), SHA-256
  `31549d2026ce81bb7fc0d5bc821801690e97528881cf3f5de093d494e349a705`.
  It derives from the retained `82183ea` ISO with SHA
  `8ec11599942f871759d7a2950b26430c8cb51a35d068283d09f348c2771e40e9`;
  only initrd, patch metadata and media checksums change. The full canonical
  builder was not rerun. Static patch/payload/installer-guard checks pass.
  Both old and new ISO hashes passed retention checks. No public ISO release.
- **Actual 600s offline/diskless VM now passes the formerly blocking hook and
  reaches systemd.** It reads only local indexes, then warns that optional cache
  work failed or timed out and continues. This proves bounded fallback, not
  successful in-guest cache generation. The separate rootless APT fixture did
  complete. Guest: 4096 MiB, TCG, software llvmpipe/VirGL, no NIC/writable disk.
- **Desktop remains unqualified.** Final captures still show firmware text;
  serial waits on `ldconfig.service` and `snapd.apparmor.service`. The capture
  command exits zero because recording completed, not because desktop acceptance
  passed. No Try click occurred. This direct boot does not test UEFI/Secure Boot,
  physical speed or native app usability in the ISO. Do not disable AppArmor to
  force a pass, or diagnose this solely as a confirmed Plasma graphics fault.
- **Actual initrd owner-control gate fails:** blank live-user password, full
  `NOPASSWD: ALL` in `25adduser`, and wildcard Polkit grants in
  `44pk_allow_ubuntu`. Both auth hooks remain byte-identical after the cache fix.
  The read-only auditor deliberately reports BLOCKED; effective allow/deny tests
  and a secure local owner-setup flow remain unimplemented. The installer blocker
  does not establish owner-only administration. No PC access policy changed.
- The QA recipe adds `initramfs-tools-core`; GUI/OpenGL dependencies from the
  previous session remain required. No new environment image was published.
  The temporary rootless lab was removed after preserving evidence and both
  ISOs; approximately **11 GiB** workspace space remains. The original compact
  image is still available but lacks these newly added dependencies until rebuilt.
  Host KVM, physical GPU and enforced Docker cgroups are still absent.
- Durable report: [OFFLINE_BOOT_QA.md](OFFLINE_BOOT_QA.md) and
  `docs/evidence/2026-11-05-offline-boot/` with all 18 attempt records, actual
  archive/auth/boot findings, CI and delivery metadata. Local bundle:
  `dist/OREZ-offline-boot-screenshots.zip`, 7,076,602 bytes, SHA-256
  `ac02434cf26fd7c54e85fc989dd43889f62bb733a6f8f15ab0d774fb27f2e6ac`.
  Earlier 80-, 534- and 340-image downloads remain in the historical entries below.

Exact next actions:
1. Verify HEAD, draft PR, implementation `d01cc72`, exact CI and both local ISO
   hashes. Read the new ledger before changing boot or security settings.
2. Rebuild/publish the documented QA environment on a supported host with actual
   KVM, usable graphics and enforced resource controls. Compare original versus
   patched offline startup through UEFI, record cache/service timings and obtain
   a visible, interactive desktop. Avoid another identical CPU-emulated retry.
3. Implement a reviewed local owner setup/authentication flow for live use;
   remove the inherited blank/passwordless/wildcard grants and exercise explicit
   authentication, deny, cancel, revocation and recovery paths. Use dummy test
   credentials; never capture owner passwords. No vendor/AI bypass is acceptable.
4. Only after those gates, qualify Calamares on disposable virtual disks:
   exact package registration, non-target disk preservation, AppArmor, LUKS,
   reboot, signed update/rollback and independent backup restore. Installer stays
   disabled and the real SSD/Windows USB remain untouched.
5. Continue actual MSI/RTX/Realme hardware, native identity, 6/16 GiB workload/
   power and licensed consumer Android runtime gates. Play Store downloads,
   Android gaming and device links are not established by browser previews.

Next-chat prompt: "Continue RezoxNemesis/OREZ-OS. Read AGENTS.md and the newest
AI_HANDOFF.md, then verify actual branch/PR/CI and artifacts. The offline APT
boot-stage fix is implemented at d01cc72 and tested, but the 600s TCG run has no
usable desktop; actual initrd owner authentication is BLOCKED. Use the next
unclosed gate, preserve all screenshots/failures and owner control, and do not
claim PC readiness, secure elevation or Play Store from static/preview checks."

## Latest verified live-boot follow-up — 5 November 2026

- Last confirmed implementation: **`d8193b7ef1c45b088e96241745776d68484768da`**,
  branch `feature/orez-live-foundation-20261104`, PR #1 draft/open/unmerged.
  Main remains `fb0661d6cfb8850104d86b3377eef12a7ecd68ed`; repository is public
  per the owner's instruction until all PC-readiness gates pass. This final
  checkpoint is documentation/evidence only with `[skip ci]`; read actual HEAD.
- Exact implementation [CI 42027937005](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42027937005)
  **passed**. Decoded job `127246748045` confirms **87 source tests**, the
  **23-path package audit at 0.1.0-2**, preview production build and **60 browser
  tests**. Full ISO job skipped; actual ISO/VM work below was local.
  [CI screenshots artifact](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42027937005/artifacts/13415300743)
  is 200,884,515 bytes, GitHub digest
  `1b2d79ee01373b563d927c9d571c038988d08086bc73dbd62a1dcfa272d3741d`,
  expires **19 November 2026, 12:34:46 UTC**. Metadata/logs verified; artifact
  ZIP not independently downloaded here. The earlier implementation `82183ea`
  also passed CI 42026148407; it is not the final harness revision.
- **New screenshot ZIP: 80 original PNGs / 200 captures / 19 local attempts**:
  https://github.com/RezoxNemesis/OREZ-OS/archive/a98c92f105bb00a7b4ecc6ffce2bf5a9db0bdbd6.zip
  Orphan branch `downloads/screenshots-2026-11-05-live-boot`; includes all six
  failed executions. Repeated identical frames are stored once. Gallery/manifest
  distinguish reports and actual VM windows. The public ZIP omits raw logs;
  local evidence retains logs and frozen fixture inputs. Delivery verification
  metadata is `docs/evidence/2026-11-05-vm-followup/github-download.json`.
- **New real development ISO built and retained locally**:
  `dist/vm-candidate/OREZ-OS-0.1-live-amd64.iso`, **5,073,338,368 bytes**
  (5.073 GB / 4.725 GiB), SHA-256
  `8ec11599942f871759d7a2950b26430c8cb51a35d068283d09f348c2771e40e9`.
  Built from **`82183ea8fbc5c1a759576a5ff0b814b936402bed`**; later changes affect
  diagnostics/docs, not ISO payload. Official signing-key/digest verification,
  static ISO structure, installation payload and disabled installer guard pass
  (qa5-08). Exported ISO checksum passes again (qa5-19). No public ISO release,
  no usable live-desktop qualification and **no installation approval**.
- Implemented normal-user, offline, diskless software OpenGL VM diagnostics,
  real QMP/SDL captures, private controls, input/digest/root rejection and bounded
  cleanup. Added QEMU GUI/OpenGL dependencies to the QA recipe. Added safe HTTP
  download resume and disk preflight credit for existing allocated input bytes;
  full signature/digest checks remain mandatory. Two interrupted downloads were
  retained as failures and successfully resumed before building.
- **Live desktop remains blocked.** Initial qa5-09/10 stopped at QMP's
  `no surface` during graphics modesetting. Corrected qa5-12 completed a
  600-second pristine control with no recognized Try screen or usable desktop;
  serial logs show offline APT/DNS retries during startup. Its successful exit
  means capture completed, not a desktop pass. OREZ UEFI qa5-13 reached
  OVMF/GRUB, then black frames; SDL capture timed out around 390 seconds.
  qa5-15 moved only host SDL windows to (0,0), fixing clipped captures; later
  frames are full 1280×800. No guest input or security setting changed by that
  correction. The final harness automates this tested host-window adjustment.
- **New owner-control blocker:** qa5-18 reads the actual upstream base's casper
  `25adduser` hook, which writes passwordless full sudo for the live account.
  Effective initrd/runtime/installed behavior remains untested. Audit/harden
  live sudo and Polkit with owner authentication before sensitive live use.
  No such rule was added or executed by this work. The installer blocker does
  not certify administrator isolation. See OWNER_CONTROL.md.
- GRUB warning attribution is now verified: qa5-14 extracts byte-identical
  configs from both actual ISOs, each containing bare `grub_platform` at line 23.
  It is inherited upstream; missing-desktop causation is not established.
- The normal-user host GL preflight passes with **software llvmpipe**, not a GPU.
  No KVM, `/dev/dri`, NVIDIA or enforced Docker resource budgets exist here.
  QA recipe was edited but no new dependency image/environment was published.
  The old compact image still needs rebuilding to include the new GUI modules.
  Temporary rootless lab was removed after preserving evidence/ISO; approximately
  16 GiB workspace space remains. Only its regenerable original-ISO cache was
  removed. No PC disk, Windows USB, firmware, credentials or access policy changed.
- Durable report: VM_GRAPHICS_QA.md and
  `docs/evidence/2026-11-05-vm-followup/` (19-attempt ledger, VM outcomes,
  image provenance, CI metadata, boot-config comparison and live-policy finding).
  Local bundle `dist/OREZ-live-boot-followup-screenshots.zip` is 5,495,085 bytes,
  SHA-256 `ae8e87d64742f5964125bd53f26c69b40ef52ad67082fbb0bd4e54df8494a94b`.
  The previous 534- and 340-image downloads remain below.

Exact next actions:
1. Verify branch/PR/HEAD and the exact passing implementation above. Read the
   latest evidence before changing boot/graphics settings. Preserve all failures.
2. Diagnose offline live startup from qa5-12's serial log and audit the actual
   initrd/live auth rules. Avoid treating its unfinished startup as a confirmed
   Plasma/VirGL failure or enabling network/security bypasses to hide the issue.
3. Publish the updated QA recipe on a supported host with actual KVM, usable
   graphics, enforced resource controls and sufficient disk. Recheck pristine
   and OREZ UEFI/desktop behavior there; no identical blind TCG reruns.
4. Qualify owner-authenticated live elevation, then actual installation only on
   disposable virtual disks: dpkg registration, non-target disk preservation,
   AppArmor, LUKS boot, signed updates, independent backup and restore.
5. Test MSI/RTX/Realme hardware, 6/16 GiB workloads and power; complete native
   identity, phone integration and consumer Android licensing/runtime gates.
   None is established by screenshots of the separate browser preview.

Next-chat prompt: "Continue RezoxNemesis/OREZ-OS. Read AGENTS.md and the latest
docs/AI_HANDOFF.md, verify GitHub branch/PR/CI and actual workspace artifacts,
then work on the next unclosed release gate. Preserve owner-only control,
public-until-PC-ready visibility, SSD/Windows USB and every failed test capture.
Do not claim a working live desktop, safe installer or Android Play Store from
processes, previews, static audits or this session's software-GL preflight."

## VERIFIED implementation, CI and 534-image download — 5 November 2026

- Last confirmed implementation commit: **`bcbaae4e88b56a3d3fd3ea10031bbde7c5ca62c3`**,
  branch `feature/orez-live-foundation-20261104`, draft/unmerged PR #1.
- Exact-commit CI **SUCCESS**: [42021318734](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42021318734),
  source job `127224513638`. Decoded logs confirm **78 source cases**, the
  expected-version **23-file package audit**, preview production build and
  **60/60 browser tests**. Full ISO job skipped. Native container checks were local.
- [Additional CI preview/screenshots artifact](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42021318734/artifacts/13411507944):
  `13411507944`, 200,821,799 bytes; GitHub reports SHA-256
  `a175a79d929703adf1b72b3e827dd14ce67bfeddd71c1683cc9a4c3ccabff20e`.
  Expires 19 November 2026 at 11:46 UTC (17:16 IST). This artifact was not
  independently downloaded locally; its metadata and job logs were verified.
- **Direct new PNG ZIP (534 images, about 124 MB):**
  https://github.com/RezoxNemesis/OREZ-OS/archive/62575c4655607163e67abefebbe5025ccd575865.zip
  Isolated orphan evidence branch `downloads/screenshots-2026-11-05-followup`.
  Downloaded successfully: 124,263,582 bytes, archive SHA-256
  `971937d5c9a436b18da280d4becedc4e6faf6366a9b5b2b167ea892f94d28102`.
  All **534 original PNG hashes** match the local bundle. GitHub may regenerate
  archive bytes; image hashes are the stable integrity evidence. Gallery and
  manifest cover 557 captures / 31 local attempts, including failures. The public
  download omits raw logs; the local workspace bundle retains them. CI captures
  are in the separate artifact above. The older 340-image download remains below.
- Bulk publication used normal authenticated Git transport after a dry run,
  avoiding hundreds of per-image API writes and the per-file ZIP size limit.
  No release upload, credential/policy bypass, merge or visibility change.
- This handoff follow-up changes documentation/evidence metadata only and uses
  `[skip ci]`. Verify its implementation diff against `bcbaae4` is empty; do not
  claim a second CI run for this documentation checkpoint.
- Source of truth: CONTINUED_QA.md, environment/README.md and the adjacent
  `docs/evidence/2026-11-05-native-followup/` ledger. Completed checks, failure
  qualifications, remaining release blockers and exact next actions are below.


## Native upgrade and controls checkpoint — 5 November 2026

- Starting confirmed source HEAD: `cb8db4e8337fd0b19e8126de2a023b942aff000d`,
  branch `feature/orez-live-foundation-20261104`; PR #1 remains draft/unmerged.
  Main is `fb0661d6cfb8850104d86b3377eef12a7ecd68ed`; repository remains public.
  This checkpoint precedes the new implementation commit. Its exact SHA and CI
  are added in the verified follow-up above this section; recheck actual GitHub HEAD.
- Native component revision is `0.1.0-2`, with one version source, exact artifact
  selection/stale-package rejection, and installed-version diagnostics. Actual
  previous-artifact upgrade passes 5 checks, preserving project data, appearance
  opt-out and private Android settings. All 10 synthetic APT recovery/error cases pass.
- Final local source: 78 tests passed (qa4-30); all 18 Python helpers and build
  shell scripts parse (qa4-31). Package audit passes all 23 paths and expected revision.
- All 4 native controls scenarios pass (qa4-29): network/Bluetooth open-close,
  Settings search/clear, dummy password mask/reveal/re-mask/clear/cancel. No
  connection is saved. No radio, pairing, password authentication or encryption
  of a saved credential was tested. Bluetooth explicitly reports no adapter.
- VLC playback/pause/seek/resume and virtual audio pass again (qa4-16). Reviewed
  qa4-27 captures establish a real SuperTux level, movement/scrolling and death
  response; no Android game, physical GPU or sustained FPS qualification.
- Expanded actual Kubuntu collision audit passes all 23 paths: run 42014023573,
  job 127199879972 on 4bb77b1, manifest identical to this revision. Original ISO
  checksum passes in CI. Report recovered from logs; artifact download was HTTP
  403. This closes static path collision only, not installation/recovery.
- Compact QA image built: `orez-qa:20261105-compact`,
  `sha256:e6427926838b638347acca36ea9ba9a168f4f0e95059391c17c1f94d4e73da3d`,
  4,173,178,310 logical bytes. Old disposable VFS images were removed after a
  verified 31-blob desktop-image backup to temporary RAM storage; source and
  screenshots remain. Environment is not published. Canonical build instructions
  and host requirements are in environment/README.md.
- New local bundle: `dist/OREZ-native-followup-screenshots.zip`, 122,584,231 bytes,
  SHA-256 `b2cc7660b7c9315916b559891d7a6f8518c7730e99008f51b0cbddaf2c7601c9`.
  Contains 534 original PNGs, 557 capture references and 31 attempt records,
  including failures. Native desktop screenshots are separate from report pages.
  The older 340-image download remains available below.
- Read-only collaborator/invitation/key/workflow-permission audit remains
  unverified (qa4-24). Available credentials cannot read those settings. No
  admin/visibility policy changed; no access-control workaround was used.
- Durable results: CONTINUED_QA.md and docs/evidence/2026-11-05-native-followup/.
  Important failed attempts and manual visual qualifications are recorded there;
  do not count qa4-16's earlier intro screen or qa4-24's audit-script exit as
  gameplay/security proof. Failed test runs were not overwritten.
- No safe installation release; approximately 5.1 GB is the historical development
  ISO size, not a newly qualified build. No SSD/USB/firmware changes.

Exact next actions:
1. Verify actual branch/PR/CI and read the latest verified checkpoint above.
2. Publish the supplied QA environment on a supported host with actual KVM,
   graphics, enforced cgroups and enough disk; do not weaken sandbox/proxy policy.
3. Reproduce visible pristine-Kubuntu and OREZ UEFI/live desktop boot on that host.
4. Qualify installation only on disposable virtual disks: registered native package,
   non-target disk preservation, effective AppArmor, LUKS boot/unlock, updates,
   independent backup and restore. Installer remains disabled until these pass.
5. Test actual MSI/RTX/Realme hardware, 6/16 GiB workloads and power behavior;
   finish consumer Android provider/licensing, browser/YouTube and phone-transfer
   gates. Signed OREZ update infrastructure and local security monitoring remain
   planned, not implemented. Keep owner-only control and public-until-PC-ready policy.


## Direct GitHub screenshot download — 5 November 2026

- Owner requested a direct GitHub ZIP containing all 340 PNG screenshots.
- Published an isolated evidence branch `downloads/screenshots-2026-11-05`,
  snapshot `7dbd3dbd9ded644c644b1af7bce0a8835a2c94a9`, containing 340 original
  PNGs, gallery, manifest and README. This is not an OS or installer release.
- Download: https://github.com/RezoxNemesis/OREZ-OS/archive/7dbd3dbd9ded644c644b1af7bce0a8835a2c94a9.zip
- Downloaded that URL successfully and verified all 340 PNG SHA-256 hashes
  against the original local bundle. Archive details: the adjacent evidence
  github-download.json. GitHub may regenerate ZIP bytes; image hashes are the
  stable proof. This ZIP omits raw log files; the original local ZIP retains them.
- The release-asset endpoint rejected upload authentication (401); no release
  was visible afterward. Used the supported Git data API and standard GitHub
  source archive instead. No credentials, security settings or policy bypasses.
- Main and implementation are unchanged; this source-branch follow-up changes
  documentation only and uses [skip ci]. Prior implementation CI remains
  42001391558 on 4bb77b1. PR #1 remains draft/unmerged.

## VERIFIED DAILY-USE COMMIT AND CI — 5 November 2026

- Tested implementation: **`4bb77b1149461b3dc1a72b29432970d91f92324b`**, branch
  `feature/orez-live-foundation-20261104`, draft/unmerged PR #1. Main remains
  `fb0661d6cfb8850104d86b3377eef12a7ecd68ed`; repository remains public.
- GitHub CI **SUCCESS**: [42001391558](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42001391558),
  job `127157215150`. Actual logs confirm **74 source tests**, **23-file package
  audit**, production preview build and **60/60 browser tests**. ISO job skipped.
  Native container tests were local, not in this GitHub job.
- [CI preview/screenshots artifact](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/42001391558/artifacts/13402323459):
  `13402323459`, 200,784,515 bytes, SHA-256
  `59c70ed821e5ee17f9a07b96aec664abeb4725f9e727d04eba56ed4452c76156`.
  Expires 19 November 2026 (14:51 IST / 09:21 UTC); recheck after expiry.
- All local captures including failures: `dist/OREZ-daily-use-QA-screenshots.zip`,
  **105,857,301 bytes**, SHA-256
  `dff73929ec712251d79c6dd93215c28f1493472520d4e693cf1ffb750468b6a9`.
  Extract and open index.html: **340 unique original PNGs covering 551 capture
  references and 25 attempt records**. Hash-set comparison verifies all unique
  PNG captures were included. Local ZIP is a supplied workspace artifact, not a
  permanent GitHub release. Two native frames and the ledger are committed.
- qa3-21's report screenshots initially failed at full disk. After reclaiming
  duplicated PNG storage without changing bytes/paths, the preserved result/log
  were rendered into 41 report screenshots. The failed build was not rerun or
  relabelled successful. qa3-25 independently verified final image export.
- New owner requirements after implementation commit are documented in
  UPDATES_AND_GUARD.md: signed upgrade path, no silent security-policy weakening,
  owner-authorized privilege grants, local bounded monitoring, uncertain alerts
  without work interruption, no perfect identity/zero-false-positive promise.
  This monitoring/update infrastructure is **not implemented**. No extra root
  service or security setting change was made to satisfy a promise on paper.
- Three proposed differentiators are in FUTURE_DIFFERENTIATORS.md; no untested
  superiority claim or automatic additional implementation is implied.
- This is a documentation/evidence-only follow-up, marked `[skip ci]`; verify
  actual HEAD and that its implementation diff from the tested SHA is empty.
  Do not claim this follow-up ran a second CI suite.
- Status: pre-alpha, no safe install release. Last reported development ISO is
  approximately 5.1 GB; latest changes are not in a newly qualified ISO and final
  installed size is unknown. The 4.22 GB QA dependency image is **not** the OS.

## DAILY-USE IMPLEMENTATION CHECKPOINT — 5 November 2026

This section supersedes older counts/resource-profile wording below.

- Starting verified HEAD: `3aef3fe12965cf11bb3b5895afc5ac228eac9124`, branch
  `feature/orez-live-foundation-20261104`; PR #1 draft/unmerged; main unchanged.
  This checkpoint is prepared before the new implementation commit. Exact
  committed-source CI and final commit are recorded in the follow-up above it.
- Implemented: original owner wallpaper packs (Rest default/Horizon optional),
  experimental normal-user Android development manager, bounded guest settings,
  memory admission check, one-shot performance diagnostics, native power/network/
  Bluetooth/files shortcuts and read-only connection status. No privileged helper,
  automatic Android/AI load or consumer Play certification claim.
- Local source checks: 74 passed (qa3-23); package 23-file audit passed (qa3-24);
  preview 60/60 passed with owner wallpaper (qa3-08). Native Settings and actual
  VLC play/pause/seek/decoded virtual audio passed (qa3-09). See DAILY_USE_QA.md
  for failures and the limited SuperTux process/input result (intro frames only).
- Working Play Store/Android games are **not delivered**. Google SDK use is for
  permitted development/testing; no SDK or guest installed, KVM absent, consumer
  provider/licensing/isolation still unresolved. Free casual games are the first
  requested Android targets. Google never gains a host administrator identity.
- QA image built: `orez-qa:20261105`, ID
  `sha256:3d500a65817e2d44d70a90d63ffab2db8fb0d3688a7c0bb66eae7af4c5215308`.
  Native apps, Java, QEMU/OVMF and network/Bluetooth tools installed; normal-user
  preflight/QEMU/Java ran. Environment not published. Its documentation gives
  exact build steps and provider requirements. Final build qa3-25 passed after
  failed trust/mode/storage attempts, all retained.
- Rootless Docker does **not enforce** configured RAM/CPU profiles. Historical
  2/4 GiB and new 6 GiB labels are not performance certification. New runner
  enforcement guard passes its rejection test. No KVM/GPU; Brave sandbox and
  YouTube proxy blocks remain. Test storage is nearly full; no blind retries.
- Network/phone requirement: standard visible Wi-Fi, internet, Bluetooth,
  Realme hotspot/USB tethering, LAN/Bluetooth/USB transfers and scrcpy mirroring.
  Native page open/close/search/dummy-password screenshots still pending due
  disk-limited container startup. CONNECTIVITY.md specifies actual hardware tests
  and safe controls; latest protocol versions depend on the radio hardware.
- RAM channels: CPU/firmware configure dual-channel, Linux uses it. Owner DIMM
  count/placement remains unknown; do not claim verified mode or silently tune
  XMP/voltage. See HARDWARE.md.
- Ownership: owner admin verified, full collaborator/app/key audit incomplete;
  no access settings changed. Public now; private only after PC-readiness gates.
- No new ISO, physical-device access, installer approval or recovery proof.
  The expanded 23-path payload needs a fresh signed-base collision audit.

### Exact next actions

1. Verify new branch head and source CI, then preserve final evidence metadata.
2. Publish documented QA environment on ≥80 GiB host with supported KVM, graphics,
   cgroup enforcement and browser sandbox. No policy bypass or fake devices.
3. Capture real NetworkManager/Bluetooth Settings open/close/search/password-mask
   dialogs with dummy data. Test SuperTux's active starting level, not just intro.
   Then qualify visible upstream/OREZ ISO boot and disposable-disk installation.
4. Test actual Realme/MSI radio/tethering/mirroring/file-transfer matrix and target
   NVIDIA/Secure Boot, 6/16 GiB performance, energy/stability and RAM layout.
5. Complete consumer Android provider review and real Play Store/game validation.
   Preserve owner-only administration and finish actual GitHub access audit.
6. Keep PR draft, main/physical disks untouched. Update this handoff with evidence,
   not inferred successes; private repository transition waits for PC readiness.

> Correction, 5 November 2026: Docker reports `MemoryLimit=false` and
> `CgroupDriver=none`. Earlier 2/4 GiB and current 6 GiB profiles were requested
> configurations, not enforced limits. Native successes remain component
> evidence; no low-RAM full-OS performance was established.


## FINAL VERIFIED EXPANDED-QA COMMIT / CI — 2026-11-05

- Implementation commit: **`ba8b86adf979e553ad3bfefae6ff6856dd4afa0f`**, branch `feature/orez-live-foundation-20261104`, [draft PR #1](https://github.com/RezoxNemesis/OREZ-OS/pull/1), still unmerged. Main remains `fb0661d6cfb8850104d86b3377eef12a7ecd68ed`.
- **GitHub CI SUCCESS:** [41988662713](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41988662713), source job `127115379957`. Verified logs: **52 source tests**, package build and **16-file audit**, production preview build, **60/60 browser cases in one run**. Full ISO job skipped as intended. Native container checks ran locally, not in this GitHub job.
- [Download the CI preview and screenshots](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41988662713/artifacts/13397520627): artifact `13397520627`, 139,649,053 bytes, SHA-256 `2c9372dde9e5bc092a1e5973b9b171ad36be104844818265727a5da53780ca38`, expires **19 November 2026 at 07:41 UTC**. Do not claim continued download availability after expiry without checking.
- **All local test screenshots, including failures:** `dist/OREZ-expanded-QA-screenshots.zip`, 46,186,436 bytes, SHA-256 `bb542c3eab9c51a058e36b4b2cec845449a0503637e65270a06ec497b48d84cb`. Extract and open `index.html`. It contains **152 unique unedited PNGs covering 381 original capture references**, all 16 local attempt records and raw logs/results. Exact duplicates are stored once, with original paths mapped in `manifest.json`; hash-set comparison confirmed every unique saved PNG is included. Local gallery: `dist/expanded-QA-gallery/index.html`. Full Playwright viewers/traces remain in `dist/evidence/qa2-*` and are omitted from the compact screenshot bundle.
- Durable local-run ledger, four images and scenario assertions: `docs/evidence/2026-11-05-expanded-qa/`. The ZIP is a supplied workspace artifact, not a permanent GitHub release/download. The CI artifact covers GitHub source/browser checks, not local native screenshots; distinguish them.
- This checkpoint is a **documentation-only follow-up**, marked `[skip ci]`, to the tested implementation above. Verify actual HEAD and its code diff at the next session. No second source/ISO run is needed merely for recording these results.
- **Still not an installable release:** native container graphics do not prove ISO/UEFI boot, target NVIDIA/Secure Boot, Android pairing, Calamares, encrypted installation or full-system recovery. All physical disks/USB/firmware remain untouched.


## EXPANDED QA CHECKPOINT — 2026-11-05

This section supersedes earlier component-testing claims. The whole OS remains incomplete.

- Starting verified HEAD: `e4846c0babafcdfd9081519a76bd2db7e892faad`; branch `feature/orez-live-foundation-20261104`; [PR #1](https://github.com/RezoxNemesis/OREZ-OS/pull/1) remains draft/unmerged; main `fb0661d6cfb8850104d86b3377eef12a7ecd68ed`. The final implementation/CI annotation above is now verified; local native results remain separate from CI.
- **Real native desktop achieved in the workspace:** KWin Wayland/Plasma 6.6.6 nested in Xvfb on isolated Ubuntu 26.04.1, actual OREZ wallpaper, Settings, Dolphin, Konsole and launcher. Five native interaction/restart scenarios passed in both 4 GiB/2 CPU (`qa2-15`) and 2 GiB/1 CPU (`qa2-16`) profiles. Frames manually reviewed. Window tests use the KWin API; launcher uses actual mouse input. Desktop/panel/wallpaper state and open application windows survive Plasma restart.
- Fixture constraints: software Mesa llvmpipe, no KVM/DRI/GPU, host devices, bind mounts, privileged container or runtime network. KWin's scheduling file capability was **removed only inside the disposable test layer**, code hash unchanged, no-new-privileges enabled. Full system bus, audio, portals, authentication/login and hardware behavior are not tested. This is **not an ISO boot**, and does not close M1.
- **60/60 preview cases passed locally** (`qa2-12`): two viewport profiles; malformed/blocked/full storage, offline/reload, real consented worker update, navigation/search, demonstrative permission reset, sensitive browser API non-use, responsive layouts and eight automated WCAG scans. Fixed genuine sessionStorage update bug using in-memory consent. Physical Android remains untested.
- **10/10 real APT scenarios passed** (`qa2-04`): synthetic version fixture upgrades, rejected unattended downgrade, explicit package downgrade, corrupt/unresolvable packages, ordinary-user denial, purge/reinstall and preserved user files/opt-out. No signed repository or whole-system rollback proof.
- **11 native capability scenarios have passing evidence:** ten in `qa2-06` (overall failed because the GL selector was wrong), corrected OpenGL scenario in `qa2-10`. Real C++ build/run, Git, SQLite, Unicode files/archive restore, privilege denial, private-filesystem ENOSPC/recovery, process memory-allocation failure, FFmpeg H.264/AAC encode/decode and Blender CPU render. OpenGL is software only; no game/CUDA/model benchmark.
- **52 source regressions and shell/Python syntax passed** (`qa2-13`); npm audit reported zero known vulnerabilities (`qa2-14`). Changed shell syntax is included recursively. PR CI will rerun on the exact implementation commit.
- Complete evidence and limits: [QA_SCENARIOS.md](QA_SCENARIOS.md). Durable ledger (all 16 local attempts, hashes, exit statuses), scenario JSON and four real images: [expanded QA evidence](evidence/2026-11-05-expanded-qa/README.md). Local full bundle/gallery are generated under `dist`; never claim they are permanent GitHub artifacts.
- Failures retained: initial capability execution denial, unnecessary compositor dependency, worker-storage bug, ineffective browser interception, wrong GL selector and empty Plasma response parsing. Successful follow-ups are explicit; no failed result was overwritten.
- Manual integration workflow now includes package transition checks and optional `desktop_capabilities` (default false); seven-day artifacts. Do not run an expensive ISO job just for these changes. No installation media has been released, and no user's NVMe/USB/firmware was accessed.

### Exact next actions

1. Verify actual PR HEAD against the final checkpoint above. CI `41988662713` passed for implementation `ba8b86adf979e553ad3bfefae6ff6856dd4afa0f`; preserve/download its evidence before expiry. Repeat checks only after relevant changes or a new unresolved concern.
2. Obtain an environment capable of a real UEFI boot and usable guest graphics; compare upstream and the rebuilt OREZ image with identical firmware/device settings. The successful nested container is a useful component control, not a replacement for that gate. Avoid blind repeats of the known all-black CPU-only QEMU setup.
3. Test the inactive Calamares candidate only on disposable virtual disks: installed dpkg registration and OREZ persistence, reboot, correct AppArmor policy, LUKS2/Btrfs, cancellation, non-target disk preservation, snapshots and independent restore. Keep the public installer blocked until demonstrated.
4. Fix/qualify remaining native visual details (wallpaper SVG texture warning, contrast/blur fallback, launcher/session assets), full desktop audio/portals/authentication, and move runtime welcome HTML out of documentation with a renewed upstream collision audit.
5. Only after those gates, perform MSI/RTX/Realme/Secure Boot live-hardware qualification, signed update infrastructure, redistribution review and release. Keep physical data and Windows recovery media untouched.


## ARCHIVED PREVIOUS COMMIT / CI CHECKPOINT — 2026-11-05

- Published implementation: **`d496601e443ed3a525ac22b7d9736391b3e256f2`**, branch `feature/orez-live-foundation-20261104`, [draft PR #1](https://github.com/RezoxNemesis/OREZ-OS/pull/1), unmerged. Main remains `fb0661d6cfb8850104d86b3377eef12a7ecd68ed`.
- **GitHub CI SUCCESS:** [41982877782](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41982877782), source job `127096789431`. Verified logs report **52 source tests passed**, package build and 16-file path/mode/owner audit passed, production preview build passed, and **all 14 desktop/mobile browser tests passed in one run**. The expensive ISO job was skipped as intended.
- [Download the verified preview and screenshots](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41982877782/artifacts/13395230363): artifact `orez-source-and-preview-evidence`, 30,745,743 bytes, SHA-256 `322fd2210d85ada3aa83a18d5a164808543a4e2f21f4ad0c61b438646166cc10`, 14-day retention. It includes `OREZ-Preview.html`, production assets and all CI test screenshots/logs. Download before expiration.
- All local attempts, including failures: `dist/OREZ-test-evidence.zip`; gallery `dist/evidence/index.html`. This is a workspace artifact, not committed Git data. The durable ledger and four representative genuine captures are committed under `docs/evidence/2026-11-05-session/`. The portable file is `dist/OREZ-Preview.html`; it is a browser design preview, not an APK or OS.
- This final checkpoint is a **documentation-only follow-up** to the tested implementation, marked `[skip ci]` to avoid repeating expensive setup for a result annotation. Do not claim the follow-up itself ran CI. Always inspect actual HEAD, the code diff and the run's head SHA before continuing.
- Native package lifecycle passed locally (run 19); it was not rerun in GitHub. Its manual workflow is defined on the development branch; GitHub's dispatch UI may require that workflow to exist on the default branch. Use the documented local command while the PR remains draft; do not merge merely to expose a dispatch button.
- **OS release remains incomplete:** no new ISO after the builder fix, no visible booted Plasma qualification, no safe installer/recovery or physical NVIDIA/Secure Boot/Android validation. Next actions below remain binding. No user's disk, USB or firmware was touched.

## CURRENT SESSION CHECKPOINT — 2026-11-05, implementation resumed

### Repository and mode
- Implementation is authorized; work resumed in Default mode. Repository verified accessible; branch `feature/orez-live-foundation-20261104`, draft/unmerged [PR #1](https://github.com/RezoxNemesis/OREZ-OS/pull/1), main unchanged.
- Starting verified commit: `27aeece85b8057259ccbaba8abfc455b3bc7c286`. Its source CI [41938523642](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41938523642) succeeded. This checkpoint is prepared before the new implementation commit; see the final commit/CI checkpoint above the archived history after publication. Verify actual HEAD before editing.
- The consolidated blueprint is `docs/MASTER_BLUEPRINT.md`. It now describes the real repository state and reconciles the original-code licensing policy. Original OREZ code/artwork remains owner-reserved, third-party obligations remain intact.

### Implemented and locally verified
- Responsive React/TypeScript/Vite design preview: workspace, searchable appearance settings, preference reset/persistence, demonstrative phone consent/revocation, blocked installation status, reduced motion, keyboard access, offline cache, and portable single-file HTML. This has **no native system, clipboard, device, shell or pairing access**. Android remains installed on the Realme.
- Desktop/mobile browser checks: 12 cases passed in run 10; offline cases failed, were corrected, then both passed in run 13. Preserve the failed results. The subsequent GitHub job must establish the full suite on committed source.
- New evidence runner captures actual output/status/source digest and screenshots for every run, including failures. Playwright captures every test and full-page views. Unique per-run directories prevent overwriting screenshots; a gallery links reports and frames. CI artifacts retain source/preview evidence 14 days. Package integration has a separate manual-only workflow.
- Native package now declares `systemsettings` and `kdeconnect` dependencies. Real APT tests exposed a **permission bug**: restrictive checkout modes became inaccessible installed paths. Package, install payload and live-overlay builders now copy to fresh staging with 0755 directories/commands and 0644 data. The archive audit rejects bad modes/owners. **52 source/regression tests and the 16-file archive audit passed** in run 18.
- **Real package lifecycle passed** in run 19: dependency-satisfied APT install, all 16 dpkg-owned files, ordinary-user status and appearance controls, same-version reinstall, a real native KDE System Settings window, purge, unchanged unrelated user-data hash, retained KDE applications and clean dpkg audit. Package SHA-256: `a4ee08847f949da4b9a1a71832e580991469580cc5d06ac6d53f8cece9c9fce7`.
- Native window screenshot is from Ubuntu 26.04.1 in Docker/Xvfb, **not a booted OREZ ISO, Plasma session or GPU test**. Container runtime had no network, host block devices, privileged mode or bind mounts. Dependency image: `sha256:ae418b365bc1ab63493a48bbe600430daf1e5999db6de655aa63ba437fac1985`; exact test inputs have separate hashes. Its older embedded scripts are unused: current scripts are copied into `/input` and explicitly invoked by the orchestrator.
- `npm audit --audit-level=high` reported zero known vulnerabilities in run 14; this is not a security certification. Dependencies are locked; grouped Dependabot configuration is added.

### Failures preserved and material limits
- Run 01 tests passed but its first screenshot render hit managed-browser file URL restrictions; rendering the preserved escaped report via `setContent` fixed capture without changing browser policies or rerunning tests.
- Preview failures: CSS import in run 02; generated-worker syntax in run 04/diagnostics 05–06; public-asset `Vary: Origin` cache mismatch in run 10. Corrected with build-time syntax validation and scoped caching of explicit public assets; offline acceptance passed run 13.
- Package failures: APT `--no-download` pathname error in run 11; minimized-container documentation omission in runs 15–16; ordinary-user permission denial in run 17. Ordinary APT still runs with networking disabled. The fixture explicitly includes only OREZ docs to represent a non-minimized desktop. Permissions are fixed in the builder rather than bypassing the ordinary-user assertion.
- Runtime welcome HTML under `/usr/share/doc` needs relocation before supporting minimized hosts, with a new upstream path-collision check. Version upgrade/downgrade, signed updates and package recovery are not established by reinstall.
- No new ISO was built this session. Changed staging requires a future ISO build/boot test. Earlier black VM frames are not attributed to the new permission finding; their checkout environment differed. No `/dev/kvm` or `/dev/dri` was exposed locally. A suitable graphics environment is still needed.
- Calamares guard remains active; installed-root package registration, Btrfs/LUKS2, backup/restore, dual boot, Secure Boot/NVIDIA/MSI/Realme tests and release signing/distribution remain unqualified. **No safe installer ISO or completed OS is claimed.**

### Evidence and next actions
1. Read `docs/evidence/2026-11-05-session/ledger.json` and the representative screenshots. Full local run folders are `dist/evidence/01-*` through `20-*`; failed attempts are included. User receives a downloadable full gallery bundle. GitHub artifacts expire; do not invent access after expiry.
2. Verify the new PR head and complete source/package/browser CI results. Fetch screenshots from `orez-source-and-preview-evidence`; failures are uploaded too. Do not dispatch a full ISO simply to validate docs or the browser preview.
3. Qualify a real visible upstream Plasma desktop on a suitable graphics-capable VM, then test OREZ with identical firmware/devices. Capture actual frames and KWin/session logs. Xvfb Settings does not close M1.
4. Execute Calamares in a disposable virtual-disk fixture: prove OREZ package registration and persistence through reboot; remediate installed AppArmor policy; validate unencrypted and LUKS2/Btrfs paths, cancellation, non-target disks and independent restores. Keep the real-user installer blocked until these pass.
5. Add package version-upgrade/downgrade tests and a signed maintained package source. Then qualify live-only MSI/RTX/Realme hardware using separate, verified media and explicit installation safeguards.
6. At session end update this checkpoint with verified commit, branch, PR, CI outcomes, artifact locations, known risks and exact next steps. Preserve the NVMe, Windows USB, authentication boundaries and user-visible controls.

## ARCHIVED CHECKPOINT — earlier on 2026-11-05

- Development branch `feature/orez-live-foundation-20261104`; current implementation head before this documentation commit: `04bbec81577db61f3204026618f527bef47520ed`. PR #1 is still **Draft / unmerged**, main unchanged. Verify the live HEAD before modifications.
- **M1:** Real Kubuntu 26.04.1 remixed OREZ ISO built and Linux casper live-root/OREZ overlay verified. After Try, SDDM/Plasma processes start in QEMU but the visible desktop is black. **The same zero-lit-pixel black desktop occurs on untouched original Kubuntu** in the same software-only VirtIO 2D QEMU: see [original-control run 41889832695](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41889832695), official source checksum PASS and welcome screen visibly rendered before clicking Try. This is a shared VM display limitation, not a diagnosis of real NVIDIA hardware; GUI and physical/UEFI acceptance remain UNVERIFIED.
- **M2:** [Authentic base vs OREZ filesystem collision audit 41937702881](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41937702881) **SUCCESS**. All 16 allowlisted OREZ paths were present; no existing Kubuntu path collisions, missing files or unexpected payload files. The report explicitly states `installation_approved=false`. Only file paths were checked, not installed filesystem semantics, package ownership or rollback.
- **Debian package preflight:** [Source CI 41938238699](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41938238699) **SUCCESS**. Built native `orez-shell_0.1.0-1_all.deb` contains exactly the 16 allowlisted files, no symlinks/extras or maintainer scripts. The package has **NOT** been installed or dependency-tested in a real installed OS. Treat it as a development artifact, not a signed update.
- **Unresolved:** stock Calamares still unpacks only base Kubuntu and does not install the OREZ layer; inactive 2-source candidate, AppArmor user namespace live override, LUKS2 crypttab, Btrfs/Snapper/Restic backups, dual boot, EFI/Secure Boot, target MSI/Ryzen/RTX 3050/Android physical compatibility, verified signed distribution. The development live media keeps Calamares disabled; NO downloadable installer ISO or SSD installation authorization.
- **Next M2 work:** qualify actual Calamares file copying and `.deb` ownership on a disposable virtual disk, then encryption/snapshot restore. **Next M1 work:** obtain a KVM/GPU-backed graphical VM or documented physical *Try-only* boot evidence, not endless headless CPU-only QEMU renders.

### Historical logs and decisions follow; older headings may describe superseded states.
## ARCHIVED VERIFIED STATE — 2026-11-04
- Repository: RezoxNemesis/OREZ-OS; development head before this handoff update: `fc6fc258bbde0d8dc1104a3d230de81275feb220`, branch `feature/orez-live-foundation-20261104`. Draft PR #1 **UNMERGED**; main remains initial-only. Verify remote HEAD again before editing.
- [Source CI 41883465838](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41883465838): **SUCCESS**, native Debian package and synthetic installation safety tests. [CI 41883769134](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41883769134) also passed handoff source status.
- [Full-image QPainter VM run 41882928635](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41882928635): **FAILURE** overall. Signed-checksum-authenticated upstream ISO, OREZ live SquashFS and OREZ install-only SquashFS built correctly. Headless diskless QEMU VirtIO: exact Kubuntu welcome recognized, user-safe `Try` action succeeded, OREZ casper live-root present, KDE Plasma/display-manager processes present, but both delayed desktop screenshots were **solid BLACK** (0% lit, one color) despite test-only `KWIN_COMPOSE=Q` experiment. Thus M1 visually usable desktop NOT qualified. The separate UEFI test reached only TianoCore/Kubuntu splash, not desktop.
- [Boot evidence artifact 13350953532](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41882928635/artifacts/13350953532) contains guest serial logs and screenshots (short retention). Guest log had delayed `snapd.apparmor`, `snapd.seeded`, and `gpu-manager`; these are **observations, not proven causes**.
- Installed-system release **BLOCKED**: stock Calamares source copies only base `filesystem.squashfs`, not installed OREZ payload; live-only `kernel.apparmor_restrict_unprivileged_userns=0` exists; inactive two-layer candidate and disabled Calamares warning are not approved installation support. LUKS2/Btrfs/Snapper/Restic restore, EFI/Secure Boot, RTX 3050/MSI/Realme interoperability and signed distribution remain untested.
- New work should **avoid another costly full-ISO build without a distinct test hypothesis**. Efficient next choice: establish a controlled upstream Kubuntu-vs-OREZ graphics baseline (or test a different, genuinely accelerated VM), collect exact KWin logs, then validate real hardware only via a separately verified *live/try-only* distribution path. Do not disable AppArmor or force changes to real NVIDIA hardware to make a VM test green.
- No 5GB installation ISO is published. Do not erase the user's NVMe, overwrite the Windows USB, merge PR #1, or mark M1/M2 complete. See historical evidence below.

Date: 2026-11-04 (source creation; GitHub commit will be captured separately)
Repository: https://github.com/RezoxNemesis/OREZ-OS
Foundation: Kubuntu 26.04.1 LTS amd64, KDE Plasma 6
Target: AMD Ryzen 5 5600 / MSI B550M PRO-VDH WIFI / NVIDIA RTX 3050 6 GB / 16 GB DDR4 / 500 GB NVMe

## Current milestone
M1 — Real ISO generated and casper guest boot verified; graphical desktop validation FAILED; installation remains NOT QUALIFIED. Read the latest evidence below.

## Implemented source
- `build/build-live.sh`: authenticates official Ubuntu ISO SHA256SUMS with pinned CD image signing key, validates the locked upstream SHA-256, creates an original OREZ layer, and preserves upstream BIOS/UEFI boot metadata with xorriso replay.
- `build/check-iso.sh`: checks ISO structure; explicitly not boot verification.
- `build/package-shell.sh`: builds small native OREZ Debian package for qualified Kubuntu hosts.
- `overlay/`: sumi-e wallpaper, KDE first-login autostart, welcome screen, read-only diagnostic tool. No privileged or remote services.
- `tests/`: source/unit tests.

## Unverified, blocking user installation
- Live ISO actual construction and boot on OVMF and physical PC.
- Whether casper on exactly Kubuntu 26.04.1 loads `zz-orez.squashfs` as a new top layer. Confirm with mount info inside VM; if not, change approach.
- Calamares installed-system support: **not integrated**; therefore first candidate is LIVE-ONLY, not an installer.
- NVIDIA 3050 driver, Secure Boot, Wi-Fi, Bluetooth, audio, installer/recovery and safety certification.
- Signed release distribution, cloud storage, trademark/licence obligations and full physical compatibility.

## Next actions (in order)
1. Verify branch/commit and workflow results on GitHub; do not infer success from this document.
2. Run `python3 -m unittest discover -s tests -v` and `bash build/package-shell.sh` on source.
3. Build manually on a sufficiently sized Linux runner by invoking the GitHub Actions `workflow_dispatch` for `OREZ Live Candidate`, or use a trusted Linux host.
4. Verify static boot metadata and confirm actual **OVMF live boot** in a disposable VM. Capture screenshots and mounted overlay evidence.
5. Refuse installation until the OREZ layer's installed-system persistence, disk safeguards, NVIDIA/Secure Boot and recovery are verified.
6. Add legal-release approval and a financially safe large-file delivery route, then provide a real verified ISO download.

## Persistent safety rules
Never format the user's NVMe or overwrite the Windows recovery USB. Do not silently disable Secure Boot, elevate AI permissions, enable remote access, or install proprietary NVIDIA drivers without appropriate user control and tests. Do not claim built, booted, installed, or released status without recorded evidence.

## 2026-11-04: First actual ISO build (new evidence)
- GitHub run: https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41809241570
- Source commit: `fa7c59f63e03f97a418be7d1fa4725c382209c0e`
- CI source validation: **PASS**; full 5.1 GB upstream authenticated, OREZ live image constructed, ISO structure: **PASS**.
- ISO SHA-256 in ephemeral runner: `9cc63144be546d7fcc1b1c3edd091f70b404e7c1c7e080bd4fa4287234bc0137`
- **NOT** retained as download. VM boot and hardware boot at that commit: **NOT TESTED**.

### Next verification change
- Add only-if-explicitly-enabled unprivileged live-boot witness and a read-only/diskless QEMU casper smoke test. Source is implemented and locally unit tested; run success must be independently verified before claiming anything else.

## 2026-11-04 verified ISO & real casper boot results
- Source `fa7c59f63e03f97a418be7d1fa4725c382209c0e`, [CI run 41809241570](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41809241570): exact Kubuntu image signed-checksum + SHA verification **PASS**; new ~5 GB OREZ live ISO construction and ISO structure **PASS**. ISO SHA-256: `9cc63144be546d7fcc1b1c3edd091f70b404e7c1c7e080bd4fa4287234bc0137`; not retained as download.
- Source `cd24b3063d9d5361265ea1b1b88ed10163ed401a`, [CI run 41810060479](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41810060479): full ISO construction and disposable QEMU direct-kernel casper boot witness **PASS**. Local serial marker `OREZ_BOOT_PROOF=CASPER_AND_OREZ_LAYER_PRESENT` confirmed; boot log stored as small workflow artifact. QEMU was intentionally stopped by test timeout after witnessing startup (exit 124).
- **No** UEFI/OVMF firmware boot, graphical Plasma proof, physical boot, Secure Boot, NVIDIA/Wi-Fi/phone hardware certification, safe installer or released ISO is claimed by these runs.
- Current source adds read-only `orezctl security`, KDE Connect integration entrypoints, standard Settings, reversible wallpaper opt-out; verify against latest PR source CI before claiming them as tested.
- Highest priorities: UEFI smoke proof, graphical login, Calamares installer persistence and recovery in disposable VM, hardware Try mode, legally compliant ISO download. Do not touch SSD or Windows installer USB.

## 2026-11-04 UEFI VM firmware evidence and current head
- Source commit `eca6329f6408d033ec134abb806d4c704c6edfed`, [successful GitHub run 41811624570](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41811624570): package source validation, signed upstream ISO rebuild, casper QEMU boot witness, and OVMF UEFI screenshot capture all **PASS** as executed checks.
- Captured `uefi-screen.ppm.gz` from `orez-casper-boot-evidence` artifact. **Human inspection:** TianoCore UEFI firmware and Kubuntu boot splash visible; **OREZ Plasma graphical desktop NOT seen**. EFI serial text shows `GNU GRUB version 2.14` and warning `error: can't find command grub_platform`; assess warning before calling firmware path qualified. Secure Boot is not proven. No installer tested.
- New source adds launcher entries OREZ Connect, Settings and read-only Hardware Preflight. Source CI at commit `dd3d53dc1be1b658ccba76caf285c3df43c75e30` [run 41812228159](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41812228159) passed. Do not equate CI source checks with physical PC compatibility.
- Current branch: `feature/orez-live-foundation-20261104`; draft [PR #1](https://github.com/RezoxNemesis/OREZ-OS/pull/1), deliberately **not merged**.
- **Next:** fix/assess boot warning, obtain explicit KDE GUI proof, then separate OVMF Secure Boot and hardware compatibility checks. Build safe Calamares/Orez installer and Btrfs/LUKS/recovery exclusively in disposable VMs before real PC release.
- No multi-GB ISO download published; last artifact is only tiny VM boot logs/screenshot. The user's Windows recovery USB and NVMe remain untouched.

## 2026-11-04 ongoing work — installer audit source
- Added proposed `build/audit-installed-root.py` and `tests/test_installed_audit.py`, with 7 deterministic fixtures covering OREZ-installed identity, reported AppArmor issue, missing LUKS crypttab option, missing Btrfs root and escaping symlinks.
- These are **static read-only tests, not an installer or a security certification**; no user disk or USB is accessed. Run full CI on this commit before treating them as integrated. Do not claim LUKS2, snapshots, Secure Boot, NVIDIA or physical PC are qualified.

## 2026-11-04 readiness follow-up (source only)
- The UEFI emulator captures the original ~90-second screen and a later (~235-second) screen; human review is mandatory before marking KDE visually correct. A separate opt-in guest process witness now checks a live Plasma Shell and display manager without network or disk access. Verify the latest one-shot ISO build before promoting any milestone.

## 2026-11-04: stricter graphical VM test failed; must fix before M1 closure
- [GitHub run 41816102051](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41816102051): source/package **PASS**, full ISO **BUILT**, OREZ casper live-root marker **PASS**, but the new mandatory Plasma/display-manager process witness **FAIL** after the allotted QEMU run. This is a **real graphical readiness blocker**, not an overall boot success. OVMF screenshot step skipped because the separate GUI gate failed. No ISO was uploaded or installed.
- Read actual retained guest serial log and framebuffer: serial reaches `getty.target` and `Ubuntu 26.04.1 LTS kubuntu ttyS0`, but no confirmed `graphical.target` / display-manager / plasmashell. QEMU framebuffer is **black with visible pointer**. Networkless casper live boot also logged DNS failures during a background update attempt; do not confuse that with a verified desktop failure cause.
- Source improvement: test-only unprivileged GUI witness now starts at `multi-user.target` and reports display-manager, graphical and multi-user target states to isolated VM serial, even if graphical.target never starts. The workflow now captures OVMF screenshots even after a failed independent GUI process gate, provided the ISO was built. **These fixes are source-only until the next full test**.
- Temporary branch `build/live-orez-20261104-gui-gate-1` was used for the failed full CI run and is not a released or installable system. Current feature PR remains Draft. Do not merge or expose SSD installation.
- Next step: diagnose whether the direct-kernel `console=ttyS0` test causes a text-target-only boot or a genuine Plasma failure; inspect multi-user diagnostic markers and later OVMF screenshot in the next controlled build before changing the production boot path. Then implement and test Calamares installed-layer persistence and recovery solely on disposable virtual drives.

## 2026-11-04 live-only installer guard (source change)
- Added an explicit visible Calamares block for the **experimental ISO only**, returning 78 without launching the unqualified installer; added an `OREZ Installer — Unavailable` launcher and documentation. The native `orez-shell` Debian package intentionally **excludes** this override to preserve an existing host's Calamares program. Source tests and CI must pass before treating the guard as verified in a built ISO. This is not a disk-writing sandbox.

## 2026-11-04: Latest complete multi-gate VM results (authoritative)
- **Full controlled run:** [GitHub Actions #41817833118](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41817833118), source commit `ffea0796ad68315c175969db5d7469b172eeabea`, scratch branch `build/live-orez-20261104-diagnostics-2`.
- Native Debian package/source validation: **PASS**. Locked signed upstream Kubuntu 26.04.1 ISO, constructed OREZ overlay and ISO: **PASS**. Direct-kernel, offline/diskless casper OREZ filesystem witness: **PASS**. **Strict GUI gate: FAIL** — no verified Plasma shell process, and UEFI early/later screenshots both show only Kubuntu's splash. The overall full ISO job correctly returned FAILURE. No ISO published.
- Guest `OREZ_GUI_DIAG` at attempts 15 and 30: `display=active graphical=inactive multiuser=inactive`. Serial log contains a long `snapd.service` startup job, but **root cause of graphical failure remains unknown**; QEMU TCG, no network, virtual VGA and software rendering may contribute. Do not silently mask security/services just to get green CI.
- **Actual read-only Calamares source inspection:** `/etc/calamares/modules/unpackfs.conf` contains only `/cdrom/casper/filesystem.squashfs`, NOT OREZ `zz-orez.squashfs`: an install is **not** proven to retain OREZ. The upstream live image contains `/etc/sysctl.d/20-apparmor.conf` with `kernel.apparmor_restrict_unprivileged_userns = 0`. This is a reported live-only hardening override and must not silently persist in any installed system. Both were flagged **BLOCKED**.
- OVMF serial additionally logs `error: can't find command grub_platform`; firmware boots past menu to splash but must not be certified. UEFI screenshots captured around 90 and 235 seconds; **no graphical login** shown.
- Small boot evidence is GitHub Actions artifact `orez-casper-boot-evidence`, artifact ID `13315134427` (short retention). The findings above are preserved beyond artifact expiry.
- **Later feature source:** `b61f379bd5287c2dcc3ffcafefbf6d2897044ee2` adds a clearly visible *live-only* Calamares safety stub and excludes it from standalone `orez-shell` Debian package. First source run failed due an unmatched shell quote; fixed and [run #41818841716](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41818841716) **PASSED** tests/package. **The guard has not yet been ISO/VM validated.**
- Current development branch: `feature/orez-live-foundation-20261104`, [Draft PR #1](https://github.com/RezoxNemesis/OREZ-OS/pull/1). Keep **unmerged**, don't publish a user-installable ISO, don't touch owner's SSD or Windows 11 USB.
- **Next engineering actions:** investigate guest systemd/snapd/Wayland/virtual graphics and compare original Kubuntu behavior, qualify active Plasma/OVMF GUI without bypassing security, devise Calamares source layers that explicitly install OREZ and remove only live-only overrides, then disposable-virtual-disk installation/restore tests; only after those, MSI/RTX hardware Try mode and release distribution.

## 2026-11-04: Install-safe filesystem payload and next M1 diagnostic — verified source
- Source branch `feature/orez-live-foundation-20261104`, most recent implementation commit `a566ed8dfcf95e38295401082f4e37d62893b073` (verify HEAD). [Source checks #41830349537](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41830349537): **PASS** native package, test suite, shell scripts.
- Implemented `image/installer/installed-files.txt`, `build/build-install-payload.sh`, `image/installer/orez-unpackfs-candidate.conf` (inactive), and `image/installer/README.md`. The ISO builder includes a separate `orez-install.squashfs`; `build/check-iso.sh` checks its identity and that it excludes live-only services/installer guards. The standalone `orez-shell.deb` uses the identical allowlist.
- Calamares supports two ordered filesystem sources. However the two-layer config is deliberately NOT ACTIVE; the live-only `/usr/bin/calamares` warning continues to block unqualified SSD installation. The candidate excludes the reported live-only AppArmor user namespace override during base extraction. Future real disposable-VM installs must prove actual persistence and effective security; an inactive candidate is not a fix by itself.
- Added read-only `orez-gui-verify` diagnostics for systemd jobs, failed services and KDE processes, plus dynamic KVM/TCG selection for the isolated VM. These are test-only; no host disk or network attached.
- [One-shot full ISO run #41830767974](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41830767974) started from `build/live-orez-20261104-install-payload-3`: source/package and updated ISO/payload static checks **passed**; guest graphical test was **in progress at last observation**, so DO NOT claim it succeeded or failed until checking current GitHub evidence.
- **Next actions:** fetch full-run result and serial/UEFI evidence; if GUI fails, inspect new OREZ_GUI_JOBS / OREZ_GUI_FAILED_UNITS diagnostics and compare to upstream Kubuntu behavior before changing defaults. Then qualify inactive Calamares 2-layer candidate only on disposable virtual disks with LUKS2/Btrfs, recovery and non-target disk preservation. Preserve Windows USB and SSD; no ISO distribution.

## 2026-11-04: Immediate Try/Plasma CI crash diagnosed
- [Full run 41834799223](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41834799223) **FAILED** within seconds in QEMU setup, before guest Linux even started: `qemu-system-x86_64: -device usb-tablet: No 'usb-bus' bus found for device 'usb-tablet'`. It does NOT prove an OS regression. ISO and install-safe overlay were built and verified structurally.
- The earlier confirmed 1280x800 frame has "Try Kubuntu" button on the LEFT (center x≈350, y≈638), "Install Kubuntu" on right. Only the disposable, diskless and networkless QEMU guest may receive test inputs.
- Source changes add explicit `qemu-xhci` USB controller and `usb-tablet,bus=orez-xhci.0`, plus fail-closed frame layout verification (two button areas and adjacent background) before any left-button QMP click. The guest log must also include `kubuntu-installer-prompt`. Tests check both accepted and rejected PPM frames.
- New source is NOT a boot success claim. Need next source CI result and a single controlled full live VM verification. Do not publish installation ISO or touch SSD/Windows recovery USB.

## 2026-11-04: visual framebuffer evidence and virtual GPU comparison
- [Full image run 41854833186](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41854833186) at implementation `0783f969f6d415458918f4fc9ea649af537f608d`: upstream signature/ISO build/static OREZ installation payload checks PASS, guest casper OREZ live filesystem PASS, Try-selection PASS, and KDE display-manager + plasmashell process PASS. **Visual M1 gate correctly FAILED:** captured framebuffer remained virtually black with mouse pointer even after 22 and 46 seconds, both with lit_pixels=0.01% and five quantized color bins. Full workflow therefore **FAILED**. UEFI firmware output still did not establish a usable desktop. No ISO was published.
- Added `build/check-graphical-frame.py` to reject black/pointer-only frames. Unit and package validation [41854379824](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41854379824) PASS.
- The next experiment is a **test-VM-only** `OREZ_VM_VGA=virtio` backend instead of standard VGA, grounded in QEMU's documented 2D VirtIO device. Fail-closed guard refuses to click unexpected Try-screen layout and preserves rejected screenshot. Source validation [41858934338](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41858934338) PASS.
- [One-shot full run 41859076291](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41859076291) was **in progress** at handoff writing. DO NOT infer any VirtIO result until CI completes and artifact screenshots are visually inspected.
- **Release blockers persist:** Calamares still ignores the separate installed OREZ payload until an actually qualified two-source installer is implemented; live AppArmor sysctl disablement is present; encryption, snapshots, rollback, target PC/NVIDIA, security and distribution certification are untested. Live-only Calamares guard remains enabled; PR remains Draft and unmerged.

## 2026-11-04 final VirtIO retry diagnosis (run 41874348585)
- [GitHub full run 41874348585](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41874348585), source `b057a96400e53500fc40c2107184323649991d50`: signed upstream ISO and OREZ install-only SquashFS construction **PASS**; initial Kubuntu Try screen recognized **PASS**; isolated QMP Try click acknowledged **PASS**; guest OREZ live-root and Plasma/display-manager process markers **PASS**; **visual display FAILED**. Two delayed VirtIO 2D frames (22/46 secs) both entirely black (`lit_pixels=0.00%`, one color bin). The full job correctly concluded FAILURE; OVMF still no verified graphical login, no ISO published.
- The visual failure is within CPU-only QEMU/KWin Wayland, not proof of NVIDIA 3050 incompatibility. The guest serial reports long `snapd.seeded.service` startup and `kwin_wayland`, but not a demonstrated cause. KDE has public reports of Wayland/llvmpipe issues on non-accelerated QEMU; avoid equating one unsupported video adapter with physical hardware.
- Source-only follow-up: add explicitly documented `KWIN_COMPOSE=Q` experiment in `/etc/xdg/plasma-workspace/env/90-orez-vm-software.sh` **guarded** by `orez.verify=1`, which only the disposable VM test supplies. It must never enter install-only OREZ SquashFS or standalone .deb, and never change normal boot settings. The QPainter test has NOT yet been built or verified in an ISO. No unlimited retries or GPU paid infrastructure.
- Additional **live-only Calamares guard verification** in `build/check-iso.sh` briefly failed shell syntax on commit `d0003c5`; corrected and source CI **passed** at [run 41875624369](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41875624369). This changed image check was NOT part of 418743's older source snapshot.
- Latest next action: source validation for compositor experiment, one controlled full build, inspect guest framebuffer. Installer remains disabled and PR remains Draft. M1 graphical is NOT closed, M2 installer/rollback and NVIDIA/Secure Boot remain unverified.

## 2026-11-04: Local compositor guard verification; GitHub runner queued
- Development head before this test change: 6ca8878db6d50bcb5e168387f8a55ac52354756b; PR #1 remains draft/unmerged.
- Source run https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41878113197 was queued on inspection. No CI pass or full ISO/Plasma visual success is claimed.
- KDE Plasma 6 startup source supports scripts in system XDG config locations/plasma-workspace/env/*.sh (normal system directory /etc/xdg). KDE documents KWIN_COMPOSE=Q as a Wayland-only QPainter option; guest behavior on this Kubuntu build still needs a real test.
- Relevant sources: https://sources.debian.org/src/plasma-workspace/4%3A6.3.6-2/startkde/startplasma.cpp/ ; https://community.kde.org/KWin/Environment_Variables
- Local shell syntax and mock cmdline tests passed: the exact orez.verify=1 test flag selects Q; normal boots preserve an inherited backend. Permanent unit tests now cover both paths and nonmatching orez.verify=10.
- This is test-only. The installer, physical RTX 3050 boot, security and encrypted recovery remain unqualified. Do not publish an installation ISO or merge PR.

## 2026-11-04: synthetic Calamares payload rehearsal (source change)
- Added tests/test_install_manifest_replay.py with an exact candidate two-source configuration check, a real source allowlist copied to a disposable TemporaryDirectory, and positive/negative AppArmor policy fixture checks using the existing read-only offline auditor. The test explicitly asserts safe_to_install=false and excludes all VM-only services and compositor overrides. Does not execute Calamares, mount filesystems or touch actual block devices.
- See docs/INSTALLER_SYNTHETIC_TEST.md. This is a source-test addition, NOT installed-system qualification. The full-image QPainter CI run #41882466089 was **in progress** when this note was drafted; verify its final status and retained visual artifact before claiming a result.

## 2026-11-04: Verified synthetic installer suite and CI scheduling caveat
- Commit 4efe44a173fdcb3ac2d6dbc9a6cdde23e65f8731 (tests/test_install_manifest_replay.py and docs): [GitHub source CI 41883465838](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41883465838) COMPLETED SUCCESSFULLY. This verifies only code, package and synthetic TemporaryDirectory fixtures, not a real installed OS.
- QPainter full-image experiment sources and tests passed at [41880060009](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41880060009). Full ISO run [41882466089](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41882466089) constructed the ISO but its direct-kernel QEMU step was canceled during a GitHub concurrency collision after a delayed duplicate event, not a QPainter pass/failure; UEFI capture was still in progress at observation.
- Delayed duplicate run [41882928635](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41882928635) was pending with no jobs at observation. Verify both live statuses and actual artifacts before deciding whether QPainter renders. Do not start another 5 GB test based solely on stale status.
- Release gate stays BLOCKED: no visually verified OREZ desktop in full firmware test, Calamares two-layer candidate inactive, live-only AppArmor override, LUKS/Btrfs/Snapper/Restic and actual MSI/RTX/phone tests unqualified. Keep PR #1 draft and unmerged; no ISO release, SSD/Windows USB untouched.

## 2026-11-04 — QPainter full run final proof
- [Run #41882928635](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41882928635) concluded **FAILURE**. The guest saw OREZ and launched KDE after the guarded Try action, but both actual delayed QEMU desktop captures were all-black RGB images. The QPainter environment toggle is test-only and does not constitute a fix. The UEFI frame remained at TianoCore+Kubuntu splash. Artifact id 13350953532, short retention. This result supersedes any earlier 'queued/pending' QPainter note in this history.

## 2026-11-04 — Pristine upstream graphics A/B control implemented
- After QPainter full-image failure #41882928635, added a dedicated isolated baseline script `build/test-upstream-baseline.sh` and workflow `.github/workflows/orez-upstream-control.yml` to compare **unchanged original Kubuntu 26.04.1** on the same CPU-only VirtIO 2D QEMU hardware. No OREZ overlay, test-only compositor script, writable disk, network, installer or host input.
- The control verifies the immutable official ISO SHA-256, recognizes the known Try-screen pixels before a safe guest-only click, and retains two delayed screenshots + serial logs. The image itself is never uploaded. This test helps distinguish an upstream VM/KWin rendering limitation from OREZ-specific effects but is not a physical graphics test.
- Source CI: [#41887319606](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41887319606) SUCCESS (Bash syntax, native package, new no-disk/network negative tests); previous baseline source CI [#41887232244](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41887232244) SUCCESS.
- **One-shot original-Kubuntu control run** [#41887435151](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41887435151) started from `build/upstream-control-kubuntu-20261104-1` and was **IN PROGRESS** at handoff writing. It is not an OREZ build and must not be interpreted as a graphical pass until its retained framebuffer is manually inspected.
- M1/M2 are still not certified; keep PR #1 Draft/unmerged. Windows USB and NVMe remain untouched. Before another costly graphics test, inspect this A/B control and form a specific new hypothesis.

## 2026-11-05: First pristine control concluded INCONCLUSIVE, harness bug verified
- [Upstream Kubuntu A/B control 41887435151](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41887435151) finished FAILURE. Official Kubuntu ISO SHA-256 verification PASS; guest Linux reached serial login and snapd services. BUT the controller never clicked Try and collected no framebuffer because it erroneously required a `kubuntu-installer-prompt` string in the guest serial log. That string was only present in prior OREZ runs as part of `OREZ_GUI_PROCESSES` output from OREZ's own diagnostic unit, which pristine Kubuntu does not contain.
- **Therefore this run is NOT evidence whether pristine Kubuntu has working or broken graphical rendering.** Only `BASELINE NOT QUALIFIED: safe Try transition was never completed` was obtained; there was no graphical comparison.
- Follow-up source fix: use the same pinned visible 1280x800 Try-screen pixel matcher independent of OREZ logging, sampling QEMU screenshots every 10 seconds. Still refuse any QMP input for unexpected frames. Save `last-screen.ppm.gz` for failed matches. No disk/network/host input, no installer invocation. Run source CI first, then one controlled upstream VM only if source checks pass.
- M1 desktop release and M2 installer still BLOCKED; keep Draft PR #1 unmerged and do not distribute an ISO.

## 2026-11-05: Original Kubuntu control result and next installer validation
- [Pristine control 41889832695](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41889832695): official Kubuntu ISO SHA256 **PASS**, graphical Try welcome visible and guest-only Try click **PASS**, then two delayed QEMU VirtIO desktop frames **COMPLETELY BLACK** (0% lit, one color), same as OREZ. Thus CPU-only VirtIO QEMU is a **shared graphics limitation** in this test; OREZ-specific root cause NOT established, physical RTX 3050/UEFI still untested. No more blind software-only QEMU rebuilds without a new hypothesis.
- Next implementation adds `build/check-install-collisions.py` and `tests/test_install_collisions.py`, checking the **actual signed-base vs allowlisted OREZ install SquashFS file paths** at image-build time. It blocks any existing Kubuntu file overwrite, missing OREZ file or unexpected OREZ file; permits only shared directory ancestors. This is a read-only static gate and **does NOT qualify Calamares, file ownership, installed AppArmor, LUKS2, Btrfs or disk safety.** GitHub CI validation pending at the time of the commit.

## 2026-11-05: Real-image collision source gate and one-shot audit
- New OREZ filesystem file-collision analyzer and fixtures at commit `8882c70d596d66deedd36b23b6da2580da4fdb91` PASSED [source CI 41937486367](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41937486367). It detects file conflicts between the allowlisted OREZ install payload and original Kubuntu, missing files, unexpected payload files, duplicate/traversal manifest entries; static reports always say `installation_approved=false`.
- Added `.github/workflows/orez-install-collision.yml`, designed for a single explicit `build/audit-collision-*` branch. It verifies the pinned 5GB original ISO SHA256, extracts only the real base SquashFS, assembles the allowlisted OREZ install payload, compares file lists, and uploads only a tiny JSON report. No normal full-ISO remix, QEMU, installation, partitioning, or hardware access. Source CI still must be verified before any one-shot audit run.
- Pristine original Kubuntu A/B graphics control [41889832695](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41889832695) reached the Try welcome, clicked safely, and both delayed VirtIO guest frames were truly all black (0% lit). That is a shared CPU-only software VM limitation, **not** proof that physical NVIDIA graphics works; no more blind QEMU rendering reruns.
- The two-layer Calamares candidate remains inactive. Even a 0-collision report cannot certify installer file ownership, effective AppArmor, LUKS2/Btrfs, rollback, boot or SSD safety; the user-visible Calamares guard stays enabled and PR #1 remains Draft/unmerged.

## 2026-11-05: Debian package ownership preflight (source-only)
- Real-image path collision audit completed successfully: [41937702881](https://github.com/RezoxNemesis/OREZ-OS/actions/runs/41937702881) verified authentic original Kubuntu 26.04.1 ISO SHA256 and compared the actual base SquashFS against the real allowlisted OREZ installed-file SquashFS. All **16 expected OREZ file paths present, zero base-file overwrites, zero unexpected payload paths**, `installation_approved=false`. Full Calamares and dpkg-owned installation are still untested.
- Added read-only `build/verify-deb-files.py` to compare every regular file inside the built `orez-shell` Debian package to the same 16-path manifest and reject unexpected files, symlinks, maintainer scripts, malformed metadata, wrong package/architecture. Integrated it into the inexpensive source CI job after package build. Status must be checked from GitHub before claiming a pass.
- Debian file ownership will only be established after a *future actual qualified dpkg installation* on a disposable VM. Building and verifying `.deb` contents does not make the inactive Calamares candidate safe to run. Maintainer placeholder and offline repository design are pending release blockers.


## 2026-11-06 owner UX requirement — beginner-friendly, never-lost desktop
- Owner explicitly raised concern that Linux can feel coding/terminal-centric and that users can get lost without an obvious way back. Binding promise: **Simple on the surface. Powerful underneath. Never leave the user lost.**
- Added `docs/UX_PHILOSOPHY.md` as a release requirement: familiar desktop; one searchable plain-language Settings home; graphical everyday app/device/update flows; visible Back/Home/Help/Recovery; plain-language errors; safe reversible actions; progressive disclosure; accessibility; optional—not forced—terminal and developer tools. Added required first-release flows and acceptance tests.
- Linked UX contract from DESIGN_SYSTEM and ROADMAP. This is a product requirement, not an implementation claim. Actual installed OS usability still needs end-to-end demonstration and first-time-user testing. Preserve Linux's power; do not remove terminal, package ecosystem, filesystem control or development tools.


## 3.3.4 (4 Dec 2026): the Sleeping Under the Tree film as a live wallpaper

- `org.orez.live` now has a sixth scene: a film file played in a loop. `contents/ui/main.qml` keeps `LiveScene` for scenes 1-5 and loads `FilmScene.qml` (QtMultimedia `MediaPlayer` + `VideoOutput`, silent, `loops: Infinite`, crop to fill) through a `Loader` only when `Scene` is 6 and the new config key `Film` holds a file URL. If the QML fails to load (no QtMultimedia) or the player reports an error, `filmFailed` is set and scene 1 shows instead of a black desktop.
- `orez-livewall 6` (also in its menu): looks for the newest `OREZ_SleepingTree_live*.mp4` in `~/Videos/VideoStudio/Claude outputs/OREZ` (or `/usr/share/orez/livewall/sleeping-tree.mp4`), copies it to `~/.local/share/orez/livewall/sleeping-tree.mp4` when newer, writes `Scene=6` and `Film=file://...` to every desktop. The film is NOT inside the .deb (about 100 MB): it is delivered as a separate file.
- Tested in the workspace: `FilmScene.qml` alone under PySide6 + PySide6-Addons, offscreen, with the real 2K loop: playing, position advancing, duration 20 s, no error. NOT tested: inside plasmashell (WallpaperItem is not available here), hardware decoding on the PC, GPU load while it plays. The doctor report of 4 Dec showed `QtMultimedia` QML present on the PC and no mpv.
- The film's source is `wallpaper-src/OrezSleepingTree/` (film.js, engine.js, family.js, head5.js). It is drawn by VideoStudio 2 Cine (CodeScape) on the PC: `cine.render` 2560x1440, 24 s; the last 4 s are cross-faded over the first 4 s to make the 20 s loop. The 158 MB raw file is too slow to bring back whole: stage the five pieces in `out/seg/` and build the loop from them piece by piece (a single ffmpeg graph with split ran out of memory).


## 3.4.0 (4 Dec 2026): a smarter Island, the red hour, window motion, livelier glass folders

Owner's report: with two apps side by side the Island stayed a big bar and hid the windows' close/minimise buttons; it had no way to close it.
- `Wins.qml` now also reads each open window's `Geometry` and `ScreenGeometry` (TasksModel roles, inside try/catch) and sets `covered` (a window's top edge lies under the Island's place: top <= 84 px, spanning the middle +-280 px) and `edgeNear` (that window's left or right edge is within 190 px of the middle, so its buttons are under the Island). `main.qml` binds both to the view.
- `IslandView.qml` modes: hidden / sliver / mini / pill / panel. `sliver` (104x10 on the very top edge, shows only progress; `IslandDialog` y = 0) when `covered && edgeNear`; `mini` when the player is on screen, a window is maximised or covers the place, or after 25 quiet seconds on a free desktop; `pill` only on a free desktop or for 8 s after a click (`woken`); the pill no longer comes out by itself over a window, the outline pulses instead (announce or hour chime). The panel folds when the front window changes. An x on the pill (shown on hover) sets `dismissed = key` (kind|title): hidden until a different item appears.
- Motion: growing uses OutBack 430 ms (`grow`), shrinking OutCubic 270 ms; appearing drops in from the edge (translate + scale + fade, 340 ms).
- Hour chime: on the stroke of every hour the Island shows the time for 8 s with the hour in red (`chimeLeft`, item kind `hour`).
- Home clock (`HomeView.qml`): hour, colon and minutes are separate; the hour turns red at :00, swells once, cools to white over five minutes; minutes warm towards red from :55; the colon breathes each second; the clock now ticks every second (ring repaint every 5 s).
- Glass folder (`FolderView.qml`): icons fade in one after another, lift under the mouse, show their name in a chip, pop with a ripple when opened.
- New KWin effect `usr/share/kwin/effects/orez_motion` (scripted, modelled on KWin's scale effect, exclusive category toplevel-open-close-animation): windows rise in (scale 0.9, fade, 24 px) and sink out. `orez-experience-firstrun` fixes(): once (`motion-3.4.done`) turns it on, turns scale/fade/glide/squash off, turns magiclamp on, reconfigures KWin.
- Tested in the workspace (PySide6 offscreen): IslandView through free / maximised / split / woken / fullscreen / panel / dismissed / new song / chime gave the expected modes and sizes; HomeView and FolderView load without errors; the effect's JS passes a syntax check only.
- NOT tested on hardware: whether TasksModel gives Geometry/ScreenGeometry as expected on Plasma 6.6 (if not, `covered` stays false and the Island behaves as in 3.3.3), the KWin effect (if it fails to load KWin simply has no open/close animation until Scale is re-enabled in Desktop Effects), magic lamp with the left bar, the film wallpaper of 3.3.4.


## 3.5.0 (5 Dec 2026): the hour's red moon, the OREZ login screen, the OREZ welcome screen

- Red moon: the wallpaper film has a second version, `OREZ_SleepingTree_redmoon_2K.mp4` (wallpaper-src film.js with `const RED = 1`: red moon, halo, sky, moonlight, fill, hills; everything the moon lights turns red, blossoms stay silver). `FilmScene.qml` plays it from :00:00 to :04:59 of every hour: the red film starts where the white one is, a shader (`redmoon.frag.qsb`, compiled with the Qt 6.8 qsb so Qt >= 6.8 can read it; source in `redmoon.frag.src`) spreads it out from the moon with a faint red wave front over 9 s; after five minutes the red draws back into the moon over 7 s. If the shader fails to load, a plain cross-fade is used. Only one film decodes outside the two changes.
- Config keys `FilmRed` and `RedTest` (org.orez.live). `orez-livewall 6` copies both films (white: OREZ_SleepingTree_live*.mp4, red: OREZ_SleepingTree_redmoon*.mp4) into `~/.local/share/orez/livewall/`; `orez-livewall red` shows the red moon now for 45 s; `orez-livewall redmoon off|on`. firstrun turns it on after updates unless `~/.config/orez/redmoon` (off) exists.
- Login screen: SDDM theme `/usr/share/sddm/themes/orez-glass` (Qt6, pure QtQuick). `Main.qml` only loads `Login.qml` and falls back to a plain password field if Login.qml fails (this fallback was proven by a real QML error during testing). Login.qml: the film still (bg.jpg; bg-red.jpg in the first five minutes of the hour), breathing zoom, moon glow, 46 petals in the wind, the OREZ clock with the hour red, the face in a ring (spins red while checking), arrows when several users, a name field when SDDM lists nobody, a glass pill where every letter lands as a petal (newest red), a wrong password shakes and the petals fall off, the right one opens a red ring and fades to black; session chip; sleep/restart/shut down need a second click within 3 s.
- postinst writes `/etc/sddm.conf.d/zz-orez-theme.conf` (Current=orez-glass) if sddm is installed and `/etc/orez/greeter-off` does not exist; a `Current=` under [Theme] in /etc/sddm.conf is commented out (copy kept once in /etc/sddm.conf.orez-theme-backup). postrm removes the file and uncomments. `orez-greeter [status|test|on|off]` (on/off need sudo).
- Welcome screen: look-and-feel package `org.orez.glass` with only `contents/splash/Splash.qml` (+ images/night.jpg). firstrun copies it to `~/.local/share/plasma/look-and-feel/org.orez.glass` with `contents/splash/who.qml` holding the first name, and sets ksplashrc Theme once (`splash-3.5.done`). The red ring closes from the screen edge (where the login left it), draws white with the start-up stages, OREZ letter by letter, "Welcome back, <name>", opens out at stage 6.
- Lock screen: kscreenlockerrc wallpaper set once to the film still (`lock-3.5.done`); the lock screen itself is still Plasma's.
- Tested in the workspace (PySide6 6.12, offscreen, with stand-ins for SDDM's sddm/userModel/sessionModel/config/keyboard objects): login with one user (wrong then right password: shake, petals fall, then the red ring), two users (arrows), none (name field); FilmScene with two small test films through red in, hold and back; the splash through stages 0-6; postinst's sddm.conf edit and its undo on a sample file. The offscreen grabs of video came out blank, so the red wave itself was not seen, only its timing (p 0 -> 1 -> 0) and that the shader loaded.
- NOT tested on hardware: SDDM loading the theme (check with `orez-greeter test` before rebooting), ksplash with the local package, the shader on the PC's Qt, the lock screen wallpaper keys.

## 3.5.1 (5 Dec 2026): tonight's moon and the hour bell

- Home clock (`HomeView.qml`): under the date, the real phase of the moon (drawn from the synodic month, reference new moon 2000-01-06 18:14 UTC) with its name, and "red moon in N min" / "red moon now" (red during the first five minutes of the hour, when the wallpaper's moon is red).
- Hour bell: `/usr/share/orez/sounds/hour-bell.oga` (synthesised here with ffmpeg: bell partials with decay, 4.5 s). The Island rings it with the hour chime (`orez-chime play`, pw-play at 0.55, else paplay). `orez-chime off|on` (marker `~/.config/orez/chime-off`).
- Tested: HomeView renders with the moon line (offscreen); the sound file plays here only as a file check. Not tested on hardware.

## 3.6.0 (5 Dec 2026): one big update: red moon everywhere, a wallpaper that rests and reacts, focus, motion

- Drawn scenes 1-5 get the red moon too: red paintings `/usr/share/orez/livewall/red/<scene>.jpg` (made from the ink paintings with PIL: luminance to red, strongest round the moon) and the same `redmoon.frag.qsb` wave from the moon (center = the scene's first glow). Glows and half the petals turn red with it. Config `RedMoon` (default true); `orez-livewall redmoon off` sets it false and clears FilmRed.
- The wallpaper rests while a maximised or full-screen window covers its screen (`Cover.qml`: TasksModel filtered by screen/desktop/activity): the film pauses where it is, the drawing stops. Loaded by name: without org.kde.taskmanager it simply never rests.
- Mouse: the picture leans ~1.4 % away from the pointer (HoverHandler, smoothed), and a click on the empty desktop throws 14 petals (TapHandler). Config `Touch` (default true), `orez-livewall touch off`. Whether Plasma passes the pointer to the wallpaper under the desktop containment is NOT verified; if it does not, nothing happens.
- Software rendering guard: the wave counts as unavailable when `GraphicsInfo.api === GraphicsInfo.Software` (there ShaderEffect draws nothing), so it falls back to a cross-fade.
- Island: a red edge breathes while the red moon is up (first five minutes); the hour chime says "the red moon is up · until H:05"; the bell does not ring over a full-screen window.
- Focus (firstrun, once, `focus-3.6.done`): plasmanotifyrc [DoNotDisturb] WhenFullscreen=true (Plasma 6.4+ setting), KWin translucency effect on with only MoveResize=82 (windows slightly see-through while dragged/resized), dimscreen on (dims behind admin password dialogs).
- Glass folder: the opened folder swells into place (OutBack) and its tiles arrive one after another with a small bounce.
- Tested: with OpenGL (Xvfb + Mesa llvmpipe, libxcb-cursor0 installed in the workspace) the wave was SEEN for the first time: drawn scene 1 (moon turns red, a red ring travels outwards, the painting turns red behind it) and the film (white and red films in step, the cat in the same place). The stand-in WallpaperItem test: mouse move changed mx, a click made a petal burst, Cover failed to load cleanly (no task manager here). Widgets load offscreen. Not tested on hardware: Cover, pointer delivery, the KWin/notification settings.

## 3.7.0 "Personality" (5 Dec 2026)
Owner asked for 15-20 new functions, more customisation, a personality of its own, and better optimisation for games and activities, all in one update.
- **OREZ Studio** (`orez-studio`, `/usr/lib/orez/studio.py`, Meta+Comma): one settings app with pages Look, Clock, Wallpaper, Sound, Games, Focus, Sign-in, Shortcuts. Every control runs an ordinary OREZ command. `--snapshot DIR` saves each page.
- **Moods** (`orez-mood night|calm|lite`): Calm = slower motion, Night light, singing-bowl bell; Lite = still wallpaper, blur/contrast/translucency/orez_motion/dimscreen off, quick animations (remembers the live scene and brings it back).
- **Accent colours** (`orez-mood accent ivory|sakura|moon|jade|ink|amber|violet|none`): `plasma-apply-colorscheme --accent-color`; the hex also goes to `~/.config/orez/live.json` `accent`, which the Island's rings use.
- **Hour bell**: `orez-chime sound bell|glass|bowl`, `volume 10..100`, `test`, `welcome`, `get`; settings in `~/.config/orez/chime.conf`. New sounds `glass-chime.oga`, `singing-bowl.oga`, `welcome.wav` (ffmpeg-made, 48 kHz). The bell no longer rings while Game Mode is on.
- **Welcome screen** (`orez-hello sound on|off`, `name`, `on|off`, `get`, `write`): who.qml now carries `sound`; Splash.qml loads `Sound.qml` (QtMultimedia SoundEffect) only when it is on. Named orez-hello because the OS overlay package already owns `/usr/bin/orez-welcome`.
- **Game Mode** (`orez-game on|off|toggle|status|auto on|off|hud on|off|toggle|last`, `/usr/lib/orez/game.py`, Meta+Shift+G): performance power profile (previous one restored), baloo suspended, systemd-inhibit sleep/idle, DND on (only if it was off), other app units `CPUWeight/IOWeight=30` and game units 400 via `systemctl --user set-property --runtime` (restored to 100). State `~/.local/state/orez/game.json`; sessions logged to `game-log.jsonl`.
- **Auto Game Mode** in the Island (main.qml): front app matching Steam/Proton/Wine/.exe/Lutris/Heroic/emulators, full screen or maximised for 3 s -> on; no game window for 10 s -> off (only if it started it). A game you end Game Mode for by hand is not restarted while it stays open.
- **Island**: game pill (time played, GPU temperature), **Game HUD** over a full-screen game (mini form: GPU %, °C, time; Meta+G), **game summary** after a session, **morning brief** once a day (`orez-live brief`: date, weather if on, yesterday's play time), a **Modes** row in the panel (Game, Focus 25/50, Quiet), right-click Game Mode/Focus/Studio, accent-coloured rings, a light sweep across the glass on a new state, 24-hour hour chime text.
- **Focus** (`orez-focus [min] [label] | stop | status`, Meta+F): Island timer + DND + `systemd-run --user --on-active` end that rings the bell and notifies.
- **Clock**: `orez-live set h24|seconds on|off`; the home clock reads `orez-live opts` every 20 s.
- **Control Centre**: Game Mode toggle, OREZ Studio and Focus tiles; window 990 px tall.
- `orez-live`: `opts`, `brief`, `dnd on|off`, `all` now has `game` and `opts`; settable keys weather daywall h24 seconds gameAuto hud brief.
- Shortcuts in `/usr/share/kglobalaccel/` + applications: orez-studio (Meta+,), orez-focus (Meta+F), orez-game-hud (Meta+G), orez-game (Meta+Shift+G).
- Doctor: a 3.7 line (mood, bell, welcome, game status, power profile, GPU, focus, settings).
- Tested in the workspace: Python compiles, bash -n, `orez-game on/off/last` dry run (no systemd user units in the container), `orez-chime` settings, `orez-hello` writing who.qml, Studio snapshots of all 8 pages, Control Centre snapshot, Island QML offscreen (game, HUD, summary, brief, 24 h chime, panel with modes, accent ring), Splash with the sound loader (SoundEffect loads; no audio device here), home clock 24 h + seconds. Package built.
- NOT verified on the PC: anything with real KWin/Plasma (HUD over a real full-screen game, auto detection with a real Steam/Proton app id, cgroup weights under the user manager, the four new shortcuts, accent apply, moods, welcome sound at sign-in).

## 3.8.0 "Apps" (5 Dec 2026)
Owner: a login notice "Film render · Every frame in the queue is rendered" at every login; what Meta is; and "the last upgrade": his apps (YouTube on the web, VideoStudio, others) with more features and the OREZ look — watching, writing, switching, searching, and the inside look.
- Login notice: it came from `~/Videos/VideoStudio/film/render/film_render.py` (user service `film-render.service`, the Blender frame queue from Nov 2026). It announced a finished queue at every start; now only when that run rendered frames (`worked`). Written to his PC directly (not part of this package).
- **OREZ Tube** (`/usr/share/orez/browser/orez-tube`, Chromium MV3): OREZ glass look on YouTube (forces YouTube's dark theme, glass masthead/search/menus, pill chips, lifting thumbnails, white progress bar that turns red at :00-:05), Alt+K palette (search with filter prefixes w:/t:/m:/l:/s:/4k:, recent searches, other YouTube tabs via the background worker, places, actions), a search filter bar that combines filters by building YouTube's `sp` code, [ ] \ speed with per-channel memory, volume boost to 300 % (Web Audio gain) with ↑ past 100 % and Shift+wheel, glass HUD, Alt+N timestamped notes per video (copy as chapters), Alt+Z focus (no recommendations/comments/end cards, empty home), Alt+C cinema, Alt+S save frame, Alt+L loop A-B, comment drafts kept, theatre + quality (page world: `movie_player.setPlaybackQualityRange`), hide Shorts. Popup with switches. On studio.youtube.com: a ✎ snippets button in title/description boxes (saved lines; notes → chapters).
- **OREZ Glass** browser theme (`/usr/share/orez/browser/orez-theme`, dark frame/toolbar, the Sleeping Under the Tree picture on the new tab page).
- `orez-browser setup|undo|status`: copies the Chromium browsers' launchers (and installed web apps such as the YouTube app) into ~/.local/share/applications with `--load-extension=` for both (backups in ~/.local/share/orez/browser-backup, marked `X-OREZ-Browser=1`). Runs once on update (`browser-3.8.done`). OREZ Studio has a new **Apps** page with the switch. Flatpak/Snap browsers cannot read /usr/share/orez (Load unpacked there).
- **VideoStudio** (separate repo, desktop branch, commit after 2e3b8a4): `src/ui/look.ts` — the OREZ look on a PC with /etc/orez-release or ~/.config/orez: CSS variables in desktop.css (`body.vsd.orez`), hard-coded accents recoloured by hue in the style sheets (reverted for Classic), white text on accent → `--on-accent`, the red hour (`body.orez-red`, accent red, a moon in the title bar), View → Look menu, `app.look {look}`, canvas accents via `accent()`. Test tests/desktoplook.test.ts.
- Tested in the workspace: OREZ Tube in Chromium 1243 on live youtube.com (home, search with the palette's "w:" filter, the filter bar's "Over 20 min", thumbnails, dark look) and on a stand-in watch page (YouTube shows this server a robot check on watch pages): speed HUD and rate 1.2, theatre, notes with two entries, focus, palette. Both extensions load without errors (theme set in the profile). `orez-browser` setup/status/undo on sample launchers (normal, snap-style env, web app). VideoStudio: tsc clean, look test 4/4, web build screenshots classic / OREZ / red hour.
- NOT verified: Brave on his PC honouring `--load-extension` (Chrome-branded builds ignore it since 137; Brave should not), the YouTube watch page itself (player DOM changes), YouTube Studio snippets, the volume boost on real audio, VideoStudio's OREZ look inside the Electron app on his PC.

## 3.8.1 (6 Dec 2026): the welcome screen's ring closes all the way
Owner: after the password, on the welcome screen "the circle on the OREZ doesn't get complete".
- Cause: Splash.qml drew the white ring as `stage / 6` and only finished (and opened out) at stage 6. Plasma 6's ksplashqml (`splashapp.cpp`, `setStage`) calls `QGuiApplication::exit` when the stage reaches 6, before the window draws it, and kcminit no longer sends a stage, so a real login shows stages 1-5 at most: the ring stopped at 5/6 (a gap at the lower left), and the flash/open-out never played. The 3.5.0 test drove the splash through stages 0-6 by hand, which hid this.
- Now: the red ring closes in (0.9 s) onto exactly the radius the white is drawn on; from 0.65 s the white draws itself closed on its own in 1.5 s (InOutCubic); each stage only hurries it (stage 5 = closed within 0.32 s). When it closes: the red point goes out, the red ring fades under the white, a three-ring white flash runs out (0.65 s), then the ring opens out. "Welcome back, <name>" comes in at 0.6 s (was 1.2 s) so a quick start still shows it.
- Tested in the workspace (PySide6 6.12 offscreen, frames every 0.25 s, the old file beside the new): old = stuck at about 80 % with a gap at the lower left; new with a slow start (stage 5 at 3.2 s) closes at 2.0 s, flash, open-out at 3.25 s; new with a very fast start (stage 5 at 0.6 s) closes at 1.0 s. No QML errors.
- The user's own copy (~/.local/share/plasma/look-and-feel/org.orez.glass) is copied again by firstrun, which the Update Centre runs after installing.
- NOT verified on the PC: the real timing of a sign-in there (if Plasma is ready in under ~1 s the screen can still close mid-flash; nothing is left half-drawn by then).
