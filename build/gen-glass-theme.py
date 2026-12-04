#!/usr/bin/env python3
"""Builds the OREZ Glass Plasma theme frames (9-slice SVGs) at package build time."""
import os, sys
out = sys.argv[1]
def frame(r, fill_op, edge_op, top_op, prefix="", margin=None):
    # r = corner radius = border size. Canvas: r + 40 + r square.
    m = 40; W = r*2+m; p = prefix
    f = f'fill="#17171a" fill-opacity="{fill_op}"'
    a = r-1
    w = f'fill="#ffffff" fill-opacity="{edge_op}"'
    wt = f'fill="#ffffff" fill-opacity="{top_op}"'
    R = r+m
    s = []
    # every shape is a fill, so each slice's bounds are exactly its box
    s.append(f'<g id="{p}topleft"><path d="M0,{r} A{r},{r} 0 0 1 {r},0 L{r},{r} Z" {f}/><path d="M0,{r} A{r},{r} 0 0 1 {r},0 L{r},1 A{a},{a} 0 0 0 1,{r} Z" {wt}/></g>')
    s.append(f'<g id="{p}top"><rect x="{r}" y="0" width="{m}" height="{r}" {f}/><rect x="{r}" y="0" width="{m}" height="1" {wt}/></g>')
    s.append(f'<g id="{p}topright"><path d="M{R},0 A{r},{r} 0 0 1 {W},{r} L{R},{r} Z" {f}/><path d="M{R},0 A{r},{r} 0 0 1 {W},{r} L{W-1},{r} A{a},{a} 0 0 0 {R},1 Z" {wt}/></g>')
    s.append(f'<g id="{p}left"><rect x="0" y="{r}" width="{r}" height="{m}" {f}/><rect x="0" y="{r}" width="1" height="{m}" {w}/></g>')
    s.append(f'<rect id="{p}center" x="{r}" y="{r}" width="{m}" height="{m}" {f}/>')
    s.append(f'<g id="{p}right"><rect x="{R}" y="{r}" width="{r}" height="{m}" {f}/><rect x="{W-1}" y="{r}" width="1" height="{m}" {w}/></g>')
    s.append(f'<g id="{p}bottomleft"><path d="M0,{R} L{r},{R} L{r},{W} A{r},{r} 0 0 1 0,{R} Z" {f}/><path d="M0,{R} L1,{R} A{a},{a} 0 0 0 {r},{W-1} L{r},{W} A{r},{r} 0 0 1 0,{R} Z" {w}/></g>')
    s.append(f'<g id="{p}bottom"><rect x="{r}" y="{R}" width="{m}" height="{r}" {f}/><rect x="{r}" y="{W-1}" width="{m}" height="1" {w}/></g>')
    s.append(f'<g id="{p}bottomright"><path d="M{R},{R} L{W},{R} A{r},{r} 0 0 1 {R},{W} Z" {f}/><path d="M{W},{R} A{r},{r} 0 0 1 {R},{W} L{R},{W-1} A{a},{a} 0 0 0 {W-1},{R} Z" {w}/></g>')
    if margin is not None:
        mv, mh = margin   # content margins smaller than the corner slices, so a thin bar can still be a pill
        z = 'fill="#000000" fill-opacity="0"'
        s.append(f'<rect id="{p}hint-top-margin" x="0" y="0" width="4" height="{mv}" {z}/>')
        s.append(f'<rect id="{p}hint-bottom-margin" x="0" y="0" width="4" height="{mv}" {z}/>')
        s.append(f'<rect id="{p}hint-left-margin" x="0" y="0" width="{mh}" height="4" {z}/>')
        s.append(f'<rect id="{p}hint-right-margin" x="0" y="0" width="{mh}" height="4" {z}/>')
    return W, "\n".join(s)
def write(rel, r, fill_op, edge_op, top_op, margin=None):
    W, body = frame(r, fill_op, edge_op, top_op, "", margin)
    path = os.path.join(out, rel); os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "w").write(f'<?xml version="1.0" encoding="UTF-8"?>\n<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{W}" viewBox="0 0 {W} {W}">\n{body}\n</svg>\n')
# opaque-ish versions (no compositing) and translucent versions (blur behind)
write("widgets/panel-background.svg", 26, 0.93, 0.24, 0.70, (5, 14))
write("translucent/widgets/panel-background.svg", 26, 0.50, 0.26, 0.78, (5, 14))
write("dialogs/background.svg", 24, 0.95, 0.24, 0.70, (10, 10))
write("translucent/dialogs/background.svg", 24, 0.60, 0.26, 0.78, (10, 10))
write("widgets/tooltip.svg", 10, 0.95, 0.22, 0.55)
write("translucent/widgets/tooltip.svg", 10, 0.72, 0.24, 0.60)
write("widgets/background.svg", 22, 0.90, 0.24, 0.70, (10, 10))
write("translucent/widgets/background.svg", 22, 0.52, 0.26, 0.78, (10, 10))
# "solid" is what Plasma draws when a bar is opaque (a window touches it)
write("solid/widgets/panel-background.svg", 26, 0.96, 0.24, 0.70, (5, 14))
write("solid/dialogs/background.svg", 24, 0.97, 0.24, 0.70, (10, 10))
write("solid/widgets/tooltip.svg", 10, 0.97, 0.22, 0.55)
write("solid/widgets/background.svg", 22, 0.95, 0.24, 0.70, (10, 10))
