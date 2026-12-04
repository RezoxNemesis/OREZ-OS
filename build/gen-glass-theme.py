#!/usr/bin/env python3
"""Builds the OREZ Glass Plasma theme frames (9-slice SVGs) at package build time."""
import os, sys
out = sys.argv[1]
def frame(r, fill_op, edge_op, top_op, prefix=""):
    # r = corner radius = border size. Canvas: r + 40 + r square.
    m = 40; W = r*2+m; p = prefix
    f = f'fill="#0b0b0c" fill-opacity="{fill_op}"'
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
    return W, "\n".join(s)
def write(rel, r, fill_op, edge_op, top_op):
    W, body = frame(r, fill_op, edge_op, top_op)
    path = os.path.join(out, rel); os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "w").write(f'<?xml version="1.0" encoding="UTF-8"?>\n<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{W}" viewBox="0 0 {W} {W}">\n{body}\n</svg>\n')
# opaque-ish versions (no compositing) and translucent versions (blur behind)
write("widgets/panel-background.svg", 14, 0.92, 0.16, 0.34)
write("translucent/widgets/panel-background.svg", 14, 0.46, 0.18, 0.40)
write("dialogs/background.svg", 14, 0.95, 0.16, 0.34)
write("translucent/dialogs/background.svg", 14, 0.62, 0.18, 0.40)
write("widgets/tooltip.svg", 8, 0.95, 0.16, 0.30)
write("translucent/widgets/tooltip.svg", 8, 0.70, 0.18, 0.36)
write("widgets/background.svg", 16, 0.90, 0.16, 0.34)
write("translucent/widgets/background.svg", 16, 0.50, 0.18, 0.40)
