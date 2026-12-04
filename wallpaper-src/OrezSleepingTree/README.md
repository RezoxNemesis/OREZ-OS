# OrezSleepingTree (CodeScape live wallpaper source)

film.js for VideoStudio 2 Cine (`// @engine codescape`). On the PC it lives in Videos/VideoStudio/Cine/OrezMoonTree with engine.js, nature.js, three.module.js and tex/ copied from the app's web/codescape.
Render: cine.render (24 s = LOOP 20 + XF 4), then cross-fade the last 4 s over the first 4 s with ffmpeg xfade to get a seamless 20 s loop.
State 2026-12-04: 720p preview rendered on the owner's GPU (20.5 fps) and looped; owner has NOT yet approved the look; 2K render and the wallpaper player are not done.
