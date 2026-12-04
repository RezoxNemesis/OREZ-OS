// @engine codescape
// OREZ live wallpaper — "Sleeping Under the Tree", after the OREZ ink wallpaper of the same name: black and white, a full moon, one old blossom tree
// on a slope, a man resting against its trunk, petals coming down, mist in the valley. A still lens that breathes. Every shape, light and motion is code.
// Made to loop: draw LOOP + XF seconds, then cross-fade the last XF seconds over the first XF. Motions with a set period (breathing, the lens) divide LOOP.
import { THREE, V3, clamp, lerp, sm, rng } from './engine.js';
import { sky, grass, lawn, clock, T } from './nature.js';
import { man as grownMan } from './family.js';
import { refineHands, looseHand } from './motion.js';
export const LOOP = 20, XF = 4;
export const META = { name: 'OrezSleepingTree', width: 2560, height: 1440, fps: 30, order: ['night'] };
export const S = {};
export const TUNE = { exp: 1.0, moon: 1.7, petals: 1.0, mist: 1.0, glow: 0.4 };
const browser = typeof document !== 'undefined', PI = Math.PI;
const MOON = new V3(0.07, 0.40, -1).normalize(), TREE = [2.6, 0], TS = 0.62;   /* TS: the tree's size (1 = a 12 m crown) */
/* the land: a slope rising to the right, a low mound under the tree, falling away behind into a valley */
const hill = (x, z) => 0.085 * x + 0.9 * Math.exp(-((x - TREE[0]) ** 2 + (z - TREE[1]) ** 2) / 40) + 0.06 * Math.sin(x * 0.9 + 1.3) * Math.sin(z * 0.7) - 0.35 * sm((-z - 7) / 14) * (-z - 7) - 0.02 * Math.max(0, -x - 6) ** 1.5;
const grey = (v) => new THREE.Color(v, v, v);
const hash2 = (x, y, s = 0) => { const n = Math.sin(x * 127.1 + y * 311.7 + s * 74.7) * 43758.5453; return n - Math.floor(n); };
function vnoise(x, y, s = 0) { const xi = Math.floor(x), yi = Math.floor(y), xf = x - xi, yf = y - yi, u = xf * xf * (3 - 2 * xf), v = yf * yf * (3 - 2 * yf); return lerp(lerp(hash2(xi, yi, s), hash2(xi + 1, yi, s), u), lerp(hash2(xi, yi + 1, s), hash2(xi + 1, yi + 1, s), u), v); }
function fbm(x, y, oct = 5, s = 0) { let a = 0.5, f = 1, t = 0; for (let i = 0; i < oct; i++) { t += a * vnoise(x * f, y * f, s + i); f *= 2.03; a *= 0.5; } return t; }
async function texFile(name, rep, data) { if (!browser) return null; const t = await new THREE.TextureLoader().loadAsync(new URL('./tex/' + name, import.meta.url).href); t.wrapS = t.wrapT = THREE.RepeatWrapping; if (rep) t.repeat.set(rep, rep); t.colorSpace = data ? THREE.NoColorSpace : THREE.SRGBColorSpace; t.anisotropy = 8; return t; }
function canvas(w, h, draw) { if (!browser) return null; const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h); const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t; }
const glowTex = (stops) => canvas(128, 128, (g) => { const gr = g.createRadialGradient(64, 64, 0, 64, 64, 64); for (const [a, col] of stops) gr.addColorStop(a, col); g.fillStyle = gr; g.fillRect(0, 0, 128, 128); });
function taper(curve, r0, r1, seg, rad, mat, gn = 0, seed = 0) { const pos = [], idx = [], uv = [], fr = curve.computeFrenetFrames(seg, false);
  for (let i = 0; i <= seg; i++) { const u = i / seg, P = curve.getPointAt(u), N = fr.normals[i], B = fr.binormals[i], r = lerp(r0, r1, Math.pow(u, 0.75));
    for (let j = 0; j <= rad; j++) { const a = j / rad * PI * 2, wob = 1 + gn * (0.15 * Math.sin(a * 3 + u * 7 + seed) + 0.10 * Math.sin(a * 5 - u * 11 + seed * 2) + 0.06 * Math.sin(a * 9 + u * 19 + seed * 3) + 0.05 * Math.sin(a * 14 - u * 5)); pos.push(P.x + r * wob * (Math.cos(a) * N.x + Math.sin(a) * B.x), P.y + r * wob * (Math.cos(a) * N.y + Math.sin(a) * B.y), P.z + r * wob * (Math.cos(a) * N.z + Math.sin(a) * B.z)); uv.push(j / rad * 2, u * curve.getLength() * 1.2); } }
  for (let i = 0; i < seg; i++) for (let j = 0; j < rad; j++) { const a = i * (rad + 1) + j, b = a + rad + 1; idx.push(a, b, a + 1, a + 1, b, b + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); const m = new THREE.Mesh(g, mat); m.castShadow = m.receiveShadow = true; return m; }

// ------------------------------------------------------------------ the old blossom tree
async function blossomTree(E) { const G = new THREE.Group(), r = rng(17); G.position.set(TREE[0], hill(TREE[0], TREE[1]) - 0.08, TREE[1]); E.scene.add(G);
  const bh = await texFile('bark_h.jpg', 0, 1), bc = await texFile('bark.jpg', 0, 0);
  const bark = new THREE.MeshStandardMaterial({ color: grey(0.62), map: bc, roughness: 0.9, bumpMap: bh, bumpScale: 5 }), anchors = [];
  const C = (pts) => new THREE.CatmullRomCurve3(pts);
  // the trunk: thick, twisting, leaning a little to the right; roots running into the earth
  const top = new V3(0.3, 2.9, 0); G.add(taper(C([new V3(0, -0.5, 0), new V3(-0.16, 0.7, 0.1), new V3(0.22, 1.7, -0.1), new V3(0.12, 2.4, 0.04), top]), 0.86, 0.5, 40, 28, bark, 1.5, 3));
  for (let i = 0; i < 8; i++) { const a = i / 8 * 6.28 + r() * 0.5, d = new V3(Math.cos(a), 0, Math.sin(a)), L = 1.7 + r() * 1.6, sd = new V3(-d.z, 0, d.x).multiplyScalar((r() - 0.5) * 0.7); if (Math.abs(a % 6.28 - 3.14) < 0.5) continue;   /* no root where the man sits */ G.add(taper(C([new V3(0, 1.25, 0).addScaledVector(d, 0.4), new V3(0, 0.42, 0).addScaledVector(d, 0.9), new V3(0, 0.02, 0).addScaledVector(d, L * 0.6).add(sd), new V3(0, -0.16, 0).addScaledVector(d, L).add(sd)]), 0.36, 0.05, 16, 10, bark, 1.2, i)); }
  // limbs, branches and twigs: each bends, forks and thins; the blossoms sit along the last two orders
  function branch(p0, dir, len, rad, depth, sd) { const side = new V3(r() - 0.5, r() - 0.5, r() - 0.5).cross(dir).normalize(), up = new V3(0, 1, 0);
    const p1 = p0.clone().addScaledVector(dir, len * 0.35).addScaledVector(side, len * 0.12 * (r() - 0.5) * 2).addScaledVector(up, len * 0.05),
      p2 = p0.clone().addScaledVector(dir, len * 0.7).addScaledVector(side, len * 0.16 * (r() - 0.5) * 2).addScaledVector(up, len * (depth >= 2 ? 0.02 : 0.1)),
      p3 = p0.clone().addScaledVector(dir, len).addScaledVector(side, len * 0.1 * (r() - 0.5) * 2).addScaledVector(up, len * (depth >= 2 ? 0.0 : 0.2));
    const cv = C([p0, p1, p2, p3]); G.add(taper(cv, rad, Math.max(0.012, rad * 0.42), depth >= 2 ? 14 : 8, depth >= 2 ? 10 : 6, bark, depth >= 2 ? 0.7 : 0.2, sd));
    if (depth <= 1) for (let k = 0; k < (depth === 0 ? 5 : 4); k++) anchors.push([cv.getPointAt(0.25 + 0.75 * (k + r()) / (depth === 0 ? 5 : 4)), depth]);
    if (depth > 0) { const n = depth >= 3 ? 4 : 3; for (let k = 0; k < n; k++) { const u = 0.38 + 0.6 * (k + 0.3 + 0.5 * r()) / n, q = cv.getPointAt(Math.min(1, u)), tan = cv.getTangentAt(Math.min(1, u));
        const out = new V3(r() - 0.5, (r() - 0.35) * 0.9, r() - 0.5).normalize(), d2 = tan.clone().multiplyScalar(0.55).addScaledVector(out, 0.75).normalize(); if (d2.y < -0.25) d2.y = -0.25 + 0.2 * r(); d2.normalize();
        branch(q, d2, len * (0.5 + 0.2 * r()), rad * (0.48 + 0.1 * r()), depth - 1, sd * 3 + k); }
      const d3 = cv.getTangentAt(1).clone().add(new V3(0, 0.15, 0)).normalize(); branch(p3, d3, len * 0.55, rad * 0.42, depth - 1, sd + 9); } }
  const limbs = [[-1, 0.26, 0.12, 4.9, 0.33], [-0.8, 0.55, -0.45, 3.9, 0.27], [-0.25, 0.9, 0.35, 3.3, 0.27], [0.75, 0.55, 0.3, 3.7, 0.29], [0.5, 0.75, -0.55, 3.4, 0.24], [0.95, 0.3, -0.1, 3.6, 0.24], [-0.5, 0.45, 0.75, 3.2, 0.23]];
  limbs.forEach((l, i) => branch(top.clone().add(new V3(0, -0.5 * (i % 3) * 0.5, 0)), new V3(l[0], l[1], l[2]).normalize(), l[3], l[4], 3, i + 1));
  // the blossoms: clusters of small five-petal flowers, white, catching the moon
  const ftex = canvas(768, 256, (g) => { const rf = rng(3); for (let v = 0; v < 3; v++) { g.save(); g.translate(128 + v * 256, 128); g.rotate(rf() * 6); const np = v === 2 ? 6 : 5;
      for (let p = 0; p < np; p++) { g.rotate(PI * 2 / np); const L = 104 + rf() * 12, gr = g.createLinearGradient(0, -10, 0, -L); gr.addColorStop(0, '#b9b9c0'); gr.addColorStop(0.35, '#f1f1f4'); gr.addColorStop(1, '#ffffff'); g.fillStyle = gr; g.beginPath(); g.moveTo(0, -10); g.bezierCurveTo(52, -40, 46, -L + 6, 12, -L); g.quadraticCurveTo(0, -L + 16, -12, -L); g.bezierCurveTo(-46, -L + 6, -52, -40, 0, -10); g.fill();
        g.strokeStyle = 'rgba(120,120,130,0.35)'; g.lineWidth = 2; g.beginPath(); g.moveTo(0, -14); g.lineTo(0, -L * 0.7); g.stroke(); }
      for (let k = 0; k < 14; k++) { const a = rf() * 6.28, d = 10 + rf() * 22; g.strokeStyle = 'rgba(90,90,100,0.7)'; g.lineWidth = 2; g.beginPath(); g.moveTo(0, 0); g.lineTo(Math.cos(a) * d, Math.sin(a) * d); g.stroke(); g.fillStyle = '#6a6a72'; g.beginPath(); g.arc(Math.cos(a) * d, Math.sin(a) * d, 3.2, 0, 7); g.fill(); } g.fillStyle = '#77777f'; g.beginPath(); g.arc(0, 0, 9, 0, 7); g.fill(); g.restore(); } });
  const fm = new THREE.MeshStandardMaterial({ map: ftex, alphaTest: 0.45, side: THREE.DoubleSide, roughness: 0.6, color: grey(0.9), emissive: grey(1), emissiveMap: ftex, emissiveIntensity: TUNE.glow });
  const sway = (sh) => { sh.uniforms.uT = T; sh.vertexShader = 'uniform float uT; attribute float aHalf; varying float vHalf;\n' + sh.vertexShader.replace('#include <begin_vertex>', `#include <begin_vertex>
      vHalf = aHalf; vec3 ip = vec3(instanceMatrix[3][0], instanceMatrix[3][1], instanceMatrix[3][2]); float w = sin(uT * 1.6 + ip.x * 0.9 + ip.z * 0.6) * 0.6 + sin(uT * 3.1 + ip.y * 1.7 + ip.x * 2.3) * 0.4;
      transformed += vec3(w * 0.03, w * 0.012, cos(uT * 1.3 + ip.z * 1.1) * 0.02);`);
    sh.fragmentShader = 'varying float vHalf;\n' + sh.fragmentShader.replace('#include <map_fragment>', `vec4 sampledDiffuseColor = texture2D(map, vec2(vMapUv.x * 0.3333 + vHalf, vMapUv.y)); diffuseColor *= sampledDiffuseColor;`).replace('#include <emissivemap_fragment>', `totalEmissiveRadiance *= texture2D(map, vec2(vMapUv.x * 0.3333 + vHalf, vMapUv.y)).rgb * vColor.rgb;`); };
  fm.onBeforeCompile = sway; const dm = new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking, map: ftex, alphaTest: 0.45 });
  const per = 24, n = anchors.length * per, geo = new THREE.PlaneGeometry(0.105, 0.105), im = new THREE.InstancedMesh(geo, fm, n); im.frustumCulled = false; im.castShadow = true; im.customDepthMaterial = dm;
  const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), P = new V3(), Sc = new V3(), half = new Float32Array(n), col = new THREE.Color(); let k = 0;
  for (const [a, d] of anchors) for (let j = 0; j < per; j++) { const u = new V3(r() * 2 - 1, r() * 2 - 0.7, r() * 2 - 1).normalize(), R = (d === 0 ? 0.3 : 0.2) * Math.cbrt(r()); P.copy(a).addScaledVector(u, R);
    Q.setFromUnitVectors(new V3(0, 0, 1), u.clone().add(new V3(0, 0.4, 0.5)).normalize()); Q.multiply(new THREE.Quaternion().setFromAxisAngle(new V3(0, 0, 1), r() * 6.28)); const s = 0.6 + r() * 0.9; Sc.set(s, s, s); M.compose(P, Q, Sc); im.setMatrixAt(k, M); const v = (0.42 + 0.58 * Math.pow(R / (d === 0 ? 0.3 : 0.2), 1.5)) * (0.8 + 0.2 * r()); im.setColorAt(k, col.setRGB(v, v, v)); half[k++] = Math.floor(r() * 3) / 3; }   /* flowers deep inside a cluster are darker: the cluster has a body */
  geo.setAttribute('aHalf', new THREE.InstancedBufferAttribute(half, 1)); G.add(im); G.scale.setScalar(TS); return { G, n: k, anchors: anchors.length }; }

// ------------------------------------------------------------------ the man resting against the trunk: the app's own rigged person (people.js), posed by the body's own solvers
function man(E) { const p = grownMan(E, 2025, { L: { shirt: '#17171a', pants: '#111113', shoe: '#0b0b0c' } }); if (p.bagOff) p.bagOff();
  const G = new THREE.Group(); E.scene.add(G); G.add(p.root); const gx = TREE[0] - 0.86, gz = TREE[1] + 0.14, gy = hill(gx, gz); G.position.set(gx, gy, gz);
  const W = (x, y, z) => new V3(gx + x, gy + y, gz + z), gl = (x, z) => hill(gx + x, gz + z) - gy, f = new V3(-1, 0, 0), up = new V3(0, 1, 0), yaw = -PI / 2;
  const pose = (t) => { const br = Math.sin(t * PI * 2 / 4), br2 = Math.sin(t * PI * 2 / 4 - 0.6);
    p.place(0, 0, yaw); p.root.position.set(0, 0, 0); p.root.updateMatrixWorld(true);
    p.body({ pel: W(0, 0.125 + 0.002 * br, 0), pelPitch: -0.3, lean: -0.42 + 0.01 * br, chestLean: -0.1 + 0.022 * br2, twist: 0.05, side: 0.03,
      feet: { l: { p: W(-0.5, gl(-0.5, 0.15) + 0.085, 0.15), dir: new V3(-1, 0, 0.25).normalize(), pitch: 0.12, knee: new V3(-0.3, 1, 0.25) }, r: { p: W(-0.69, gl(-0.69, -0.12) + 0.075, -0.12), dir: new V3(-1, 0, -0.2).normalize(), pitch: 0.95, knee: new V3(-0.2, 1, -0.35) } } });
    for (const s2 of ['l', 'r']) { const sg = s2 === 'l' ? 1 : -1, T2 = W(-0.2 - (sg > 0 ? 0.03 : 0), 0.33 + 0.006 * br2 + (sg > 0 ? 0.02 : 0), sg * 0.035); p.reach(s2, T2, new V3(0.2, -0.5, sg * 1.0), new V3(-0.25, -0.15, -sg).normalize(), new V3(0.5, -0.85, 0).normalize()); try { looseHand(p, s2, t, { curl: 0.35 }); } catch (e) { p.grip(s2, [0.3, 0.35, 0.4, 0.45, 0.3], 0.3); } }
    const hd = new V3(); p.head.getWorldPosition(hd); p.look(hd.clone().add(new V3(-1, 0.75, 0.12).multiplyScalar(5)), 0.95);
    if (p.face) { p.face.blink = 1; p.face.smile = 0.12; if (p.faceUpdate) p.faceUpdate(t); } };
  pose(0); p.root.updateMatrixWorld(true);
  // the cloak: spread under him on the grass and up over the near shoulder, a collar, and the ring mark on the chest
  const cloak = new THREE.MeshStandardMaterial({ color: grey(0.02), roughness: 0.92, side: THREE.DoubleSide });
  { const g = new THREE.PlaneGeometry(1.5, 0.95, 26, 16), q = g.attributes.position, rc = rng(9); for (let i = 0; i < q.count; i++) { let u = q.getX(i) / 1.5 + 0.5, v = q.getY(i) / 0.95 + 0.5; { const a = u * 2 - 1, b = v * 2 - 1, k = Math.max(Math.abs(a), Math.abs(b)) / (Math.hypot(a, b) || 1), w = 1 + 0.12 * Math.sin(Math.atan2(b, a) * 5 + 1); u = 0.5 + 0.5 * a * k * w; v = 0.5 + 0.5 * b * k * w; }   /* the square sheet pulled into a ragged oval */ const x = lerp(-0.95, 0.42, u), z = lerp(-0.42, 0.5, v), edge = Math.min(u, 1 - u, v, 1 - v); q.setXYZ(i, x, gl(x, z) + 0.035 + 0.035 * Math.sin(u * 17 + v * 5) * Math.sin(v * 13) * sm(edge * 5) + 0.45 * sm((u - 0.78) / 0.22) * (0.4 + 0.6 * (1 - Math.abs(v - 0.5) * 2)), z); } g.computeVertexNormals(); const m = new THREE.Mesh(g, cloak); m.castShadow = m.receiveShadow = true; G.add(m);
    const sh = new V3(); p.arm.l.up.getWorldPosition(sh);
    const ring = new THREE.Mesh(new THREE.TorusGeometry(0.05, 0.009, 8, 36), new THREE.MeshStandardMaterial({ color: grey(0.95), emissive: grey(1), emissiveIntensity: 0.6, roughness: 0.5 })); ring.position.copy(sh).add(new V3(-0.075, -0.13, 0.062)); ring.rotation.y = -0.35; E.scene.add(ring); p.sp2.attach(ring);
    const nk = new V3(); p.neck.getWorldPosition(nk); const col = new THREE.Mesh(new THREE.TorusGeometry(0.085, 0.036, 10, 24), cloak); col.position.copy(nk).add(new V3(0.01, -0.035, 0)); col.rotation.set(PI / 2, 0.45, 0); col.scale.set(1, 1.35, 1); E.scene.add(col); p.sp2.attach(col); }
  const key = new THREE.SpotLight('#ffffff', 30, 10, 0.42, 0.75, 1.6); key.position.set(gx - 3.4, gy + 2.3, gz + 4.4); key.target.position.set(gx - 0.1, gy + 0.45, gz); E.scene.add(key, key.target);
  const glow = new THREE.Sprite(new THREE.SpriteMaterial({ map: glowTex([[0, 'rgba(255,255,255,0.5)'], [0.4, 'rgba(255,255,255,0.16)'], [1, 'rgba(255,255,255,0)']]), blending: THREE.AdditiveBlending, depthWrite: false, opacity: 0.2, fog: false })); glow.scale.set(11, 4.6, 1); glow.position.set(gx + 1.2, gy + 0.9, gz - 5); E.scene.add(glow);
  E.updaters.push(pose); return { p, G }; }

// ------------------------------------------------------------------ sky things
function moon(E) { const tx = canvas(1024, 1024, (g, w) => { const id = g.createImageData(w, w), D = id.data, c = w / 2, R = c - 8, rc = rng(8);
      const craters = []; for (let i = 0; i < 420; i++) { const a = rc() * 6.28, d = Math.sqrt(rc()) * R * 0.97, big = rc(); craters.push([c + Math.cos(a) * d, c + Math.sin(a) * d, 2.5 + big * big * big * 30, 0.5 + rc() * 0.5]); }
      const rays = [[470, 820, 300, 0.22], [690, 330, 150, 0.13], [300, 610, 110, 0.1]], seas = [[330, 310, 175, 1], [545, 285, 105, 1], [650, 405, 120, 0.95], [255, 505, 150, 0.8], [600, 545, 85, 0.75], [430, 455, 75, 0.6], [735, 300, 55, 0.9], [395, 190, 70, 0.7], [520, 690, 60, 0.45]];
      const cg = new Float32Array(w * w); for (const [cx, cy, cr, k] of craters) { const x0 = Math.max(0, Math.floor(cx - cr * 1.5)), x1 = Math.min(w - 1, Math.ceil(cx + cr * 1.5)), y0 = Math.max(0, Math.floor(cy - cr * 1.5)), y1 = Math.min(w - 1, Math.ceil(cy + cr * 1.5)); for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) { const dx = (x - cx) / cr, dy = (y - cy) / cr, d = Math.hypot(dx, dy); if (d > 1.5) continue; const rim = Math.exp(-((d - 1) ** 2) / 0.012), bowl = d < 1 ? (1 - d * d) : 0; cg[y * w + x] += k * (rim * (0.1 + 0.12 * (-dx - dy) * 0.7) - bowl * 0.1 + bowl * 0.09 * (dx + dy)); } }
      for (let y = 0; y < w; y++) for (let x = 0; x < w; x++) { const dx = x - c, dy = y - c, d = Math.hypot(dx, dy), o = (y * w + x) * 4; if (d > R + 1.5) { D[o + 3] = 0; continue; }
        const wx = x + 70 * (fbm(x * 0.006, y * 0.006, 3, 21) - 0.5), wy = y + 70 * (fbm(x * 0.006 + 9, y * 0.006, 3, 22) - 0.5); let reg = 0; for (const [sx, sy, sr, sk] of seas) reg += sk * Math.exp(-((wx - sx) ** 2 + (wy - sy) ** 2) / (2 * (sr * 0.62) ** 2)); const sea = sm((reg * 0.75 + (fbm(x * 0.009, y * 0.009, 5, 3) - 0.5) * 0.7 - 0.26) / 0.42);
        let v = 0.93 - 0.4 * sea + (fbm(x * 0.05, y * 0.05, 4, 7) - 0.5) * 0.22 + (fbm(x * 0.2, y * 0.2, 3, 11) - 0.5) * 0.07 + 1.7 * cg[y * w + x] * (1 - 0.4 * sea);
        for (const [rx, ry, rl, rk] of rays) { const ex = x - rx, ey = y - ry, ed = Math.hypot(ex, ey); if (ed < rl) { const an = Math.atan2(ey, ex), st = Math.pow(Math.abs(Math.sin(an * 9 + fbm(an * 3, 1, 2, 5) * 4)), 8); v += rk * (st * (1 - ed / rl) + Math.exp(-ed * ed / 160) * 1.6); } }
        v *= 0.72 + 0.28 * Math.sqrt(Math.max(0, 1 - (d / R) ** 2)); const b = Math.round(255 * clamp(v, 0, 1)); D[o] = D[o + 1] = b; D[o + 2] = Math.min(255, b + 3); D[o + 3] = Math.round(255 * clamp(R + 1.5 - d, 0, 1)); }
      g.putImageData(id, 0, 0); });
  const m = new THREE.Mesh(new THREE.CircleGeometry(22, 128), new THREE.MeshBasicMaterial({ map: tx, transparent: true, color: grey(TUNE.moon), fog: false, depthWrite: false })); m.frustumCulled = false; m.renderOrder = -8; E.scene.add(m);
  const halo = new THREE.Sprite(new THREE.SpriteMaterial({ map: glowTex([[0, 'rgba(255,255,255,0.26)'], [0.14, 'rgba(255,255,255,0.09)'], [0.45, 'rgba(255,255,255,0.025)'], [1, 'rgba(255,255,255,0)']]), blending: THREE.AdditiveBlending, depthWrite: false, fog: false })); halo.scale.set(120, 120, 1); halo.renderOrder = -9; E.scene.add(halo);
  const side = new V3().crossVectors(MOON, new V3(0, 1, 0)).normalize(), upv = new V3().crossVectors(side, MOON).normalize(), ctx = glowTex([[0, 'rgba(255,255,255,0.75)'], [0.55, 'rgba(255,255,255,0.3)'], [1, 'rgba(255,255,255,0)']]), CL = [];
  for (let i = 0; i < 5; i++) { const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: ctx, color: grey(0.02), opacity: 0.55, depthWrite: false, fog: false })); sp.scale.set(70 + i * 16, 7 + (i % 3) * 3, 1); sp.renderOrder = -7; E.scene.add(sp); CL.push({ sp, ph: i / 5 + 0.07 * i, y: -14 + i * 7.5, v: 0.012 + 0.004 * (i % 2) }); }
  const star = new THREE.Mesh(new THREE.PlaneGeometry(34, 0.5), new THREE.MeshBasicMaterial({ map: canvas(256, 8, (g) => { const gr = g.createLinearGradient(0, 0, 256, 0); gr.addColorStop(0, 'rgba(255,255,255,0)'); gr.addColorStop(0.85, 'rgba(255,255,255,0.8)'); gr.addColorStop(1, '#ffffff'); g.fillStyle = gr; g.fillRect(0, 0, 256, 8); }), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, fog: false, side: THREE.DoubleSide })); star.frustumCulled = false; E.scene.add(star);
  E.updaters.push((t) => { if (!E.cam) return; const P0 = E.cam.position; m.position.copy(P0).addScaledVector(MOON, 262); m.lookAt(P0); halo.position.copy(P0).addScaledVector(MOON, 268);
    for (const q of CL) { const u = (((q.ph + t * q.v) % 1) + 1) % 1; q.sp.position.copy(P0).addScaledVector(MOON, 256).addScaledVector(side, (u - 0.5) * 190).addScaledVector(upv, q.y); q.sp.material.opacity = 0.32 * sm(u / 0.2) * sm((1 - u) / 0.2); }
    const k = clamp((t - 9.2) / 1.1, 0, 1), on = t > 9.2 && t < 10.3; star.visible = on; if (on) { const d = new V3(-0.62, 0.62, -1).normalize(), a = new V3(0.8, -0.42, 0.2).normalize(); star.position.copy(P0).addScaledVector(d, 250).addScaledVector(a, -40 + 95 * k); star.quaternion.setFromUnitVectors(new V3(1, 0, 0), a); star.material.opacity = Math.sin(k * PI) ** 0.7; } }); return m; }
function stars(E) { const n = 1300, r = rng(12), pos = new Float32Array(n * 3), a = new Float32Array(n * 3); for (let i = 0; i < n; i++) { const th = r() * 6.2832, y = 0.02 + 0.98 * r() ** 1.2, q = Math.sqrt(1 - y * y); pos[i * 3] = Math.cos(th) * q * 285; pos[i * 3 + 1] = y * 285; pos[i * 3 + 2] = Math.sin(th) * q * 285; a[i * 3] = 1.8 + 4.5 * r() ** 4; a[i * 3 + 1] = r() * 6.28; a[i * 3 + 2] = 0.5 + 2.0 * r(); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setAttribute('aS', new THREE.BufferAttribute(a, 3));
  const m = new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, uniforms: { uT: T, uPx: { value: 1 } },
    vertexShader: `attribute vec3 aS; uniform float uT, uPx; varying float vA; void main(){ vA = (0.5 + 0.5 * sin(uT * aS.z + aS.y)) * smoothstep(0.0, 0.15, normalize(position).y); gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); gl_PointSize = aS.x * uPx; }`,
    fragmentShader: `varying float vA; void main(){ float d = length(gl_PointCoord - 0.5); float k = smoothstep(0.5, 0.0, d); gl_FragColor = vec4(vec3(2.6) * k * k * vA, 1.0); }` });
  const P = new THREE.Points(g, m); P.frustumCulled = false; P.renderOrder = -9; E.scene.add(P); E.updaters.push(() => { if (E.cam) P.position.copy(E.cam.position); m.uniforms.uPx.value = (E.H || META.height) / 1080; }); }

// ------------------------------------------------------------------ the ground, the far ridges, the mist
async function land(E) { const g = new THREE.PlaneGeometry(170, 120, 260, 190); g.rotateX(-PI / 2); const p = g.attributes.position, col = new Float32Array(p.count * 3), uv = g.attributes.uv;
  for (let i = 0; i < p.count; i++) { const x = p.getX(i), z = p.getZ(i); p.setY(i, hill(x, z) + 0.05 * (fbm(x * 0.6, z * 0.6, 3, 2) - 0.5)); const v = 0.5 + 0.7 * fbm(x * 0.15, z * 0.15, 4, 9); col[i * 3] = col[i * 3 + 1] = col[i * 3 + 2] = v; uv.setXY(i, x / 3.2, z / 3.2); }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3)); g.computeVertexNormals(); const [ec, eh] = [await texFile('earth_tile.jpg'), await texFile('earth_tile_h.jpg', 0, 1)];
  const m = new THREE.Mesh(g, new THREE.MeshStandardMaterial({ vertexColors: true, map: ec, bumpMap: eh, bumpScale: 2.2, color: grey(0.22), roughness: 1 })); m.receiveShadow = true; E.scene.add(m);
  const rs = rng(33), sm_ = new THREE.MeshStandardMaterial({ color: grey(0.16), roughness: 0.95, bumpMap: eh, bumpScale: 3, flatShading: false }); for (let i = 0; i < 46; i++) { const x = -15 + rs() * 26, z = -6 + rs() * 16, s = 0.05 + rs() * rs() * 0.22, st = new THREE.Mesh(new THREE.IcosahedronGeometry(s, 2), sm_); if (Math.hypot(x - TREE[0] + 1.2, z - TREE[1]) < 3.2) continue; const q = st.geometry.attributes.position; for (let k = 0; k < q.count; k++) { const n = 0.75 + 0.5 * hash2(Math.round(q.getX(k) * 50), Math.round(q.getZ(k) * 50 + q.getY(k) * 31), i); q.setXYZ(k, q.getX(k) * n, q.getY(k) * n * 0.6, q.getZ(k) * n); } st.geometry.computeVertexNormals(); st.position.set(x, hill(x, z) + s * 0.12, z); st.rotation.y = rs() * 6; st.castShadow = st.receiveShadow = true; E.scene.add(st); } }
function ridges(E) { const layers = [[-44, -4.5, 7, 0.010, 0.05, 1], [-62, -4.5, 10, 0.016, 0.07, 2], [-86, -5, 14, 0.026, 0.09, 3], [-116, -5, 19, 0.04, 0.11, 4], [-152, -5, 25, 0.058, 0.13, 5], [-196, -5, 33, 0.08, 0.15, 6]];
  for (const [z, y0, h, vt, vb, sd] of layers) { const N = 520, pos = [], col = [], idx = []; for (let i = 0; i <= N; i++) { const x = -330 + 660 * i / N, q = x * 0.0075 + sd * 13.7;
      let n = 0, a = 0.55, f = 1; for (let o = 0; o < 6; o++) { n += a * (1 - Math.abs(2 * vnoise(q * f, sd * 3.1, o + sd) - 1)) ** (o < 2 ? 1.6 : 1); f *= 2.1; a *= 0.5; }   /* ridged: sharp crests, soft valleys */
      const hh = h * (0.22 + 0.9 * n * (0.55 + 0.45 * vnoise(q * 0.4, 7, sd))), yt = y0 + hh; pos.push(x, y0 - 8, z, x, yt, z); col.push(vb, vb, vb, vt, vt, vt); if (i < N) { const j = i * 2; idx.push(j, j + 1, j + 2, j + 1, j + 3, j + 2); } }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); g.setIndex(idx); const m = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.DoubleSide, fog: false })); m.frustumCulled = false; E.scene.add(m); } }
function mist(E) { const tx = glowTex([[0, 'rgba(255,255,255,0.5)'], [0.5, 'rgba(255,255,255,0.15)'], [1, 'rgba(255,255,255,0)']]), r = rng(61), L = [];
  for (let i = 0; i < 52; i++) { const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: tx, blending: THREE.AdditiveBlending, depthWrite: false, opacity: 0.05, fog: false })); const far = r(), w = lerp(26, 90, far) * (0.7 + r() * 0.6); s.scale.set(w, w * (0.14 + 0.1 * r()), 1); E.scene.add(s); L.push({ s, x: r(), z: lerp(-30, -190, far) - 3, y: lerp(-3.5, 0.5, far) + r() * 4.5, v: (0.006 + r() * 0.01) * (r() < 0.5 ? 1 : -1), ph: r() * 6, far, o: 0.06 + 0.07 * r() }); }
  E.updaters.push(t => { for (const q of L) { const u = (((q.x + t * q.v) % 1) + 1) % 1, W = lerp(120, 380, q.far); q.s.position.set((u - 0.5) * W, q.y + 0.25 * Math.sin(t * 0.2 + q.ph), q.z); q.s.material.opacity = q.o * TUNE.mist * sm(u / 0.15) * sm((1 - u) / 0.15); } }); }

function sparks(E) { const n = 80, r = rng(31), pos = new Float32Array(n * 3), sd = new Float32Array(n * 4), a = new Float32Array(n); for (let i = 0; i < n * 4; i++) sd[i] = r();
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setAttribute('aA', new THREE.BufferAttribute(a, 1));
  const m = new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, uniforms: { uPx: { value: 1 } },
    vertexShader: `attribute float aA; uniform float uPx; varying float vA; void main(){ vA = aA; vec4 mv = modelViewMatrix * vec4(position, 1.0); gl_Position = projectionMatrix * mv; gl_PointSize = clamp(uPx * 70.0 / -mv.z, 2.0, 30.0); }`,
    fragmentShader: `varying float vA; void main(){ float d = length(gl_PointCoord - 0.5); float k = smoothstep(0.5, 0.0, d); gl_FragColor = vec4(vec3(1.0) * (k * k * k * 7.0 + k * 0.6) * vA, 1.0); }` });
  const P = new THREE.Points(g, m); P.frustumCulled = false; E.scene.add(P);
  E.updaters.push(t => { m.uniforms.uPx.value = (E.H || META.height) / 1080; for (let i = 0; i < n; i++) { const s0 = sd[i * 4], s1 = sd[i * 4 + 1], s2 = sd[i * 4 + 2], s3 = sd[i * 4 + 3], x = lerp(-13, 6, s0) + 1.5 * Math.sin(t * (0.11 + 0.1 * s1) + s2 * 20) + 0.5 * Math.sin(t * 0.53 + s3 * 9), z = lerp(-5, 9, s1) + 1.3 * Math.cos(t * (0.09 + 0.1 * s2) + s3 * 20);
      pos[i * 3] = x; pos[i * 3 + 2] = z; pos[i * 3 + 1] = hill(x, z) + 0.35 + 1.6 * s3 + 0.3 * Math.sin(t * (0.3 + 0.3 * s0) + s1 * 30); a[i] = Math.max(0, Math.sin(t * (0.5 + 0.9 * s2) + s0 * 40)) ** 4; }
    g.attributes.position.needsUpdate = true; g.attributes.aA.needsUpdate = true; }); }
function groundFog(E) { const tx = glowTex([[0, 'rgba(255,255,255,0.45)'], [0.5, 'rgba(255,255,255,0.14)'], [1, 'rgba(255,255,255,0)']]), r = rng(77), L = []; for (let i = 0; i < 16; i++) { const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: tx, blending: THREE.AdditiveBlending, depthWrite: false, opacity: 0.03, fog: false })); const w = 7 + r() * 9; s.scale.set(w, w * 0.16, 1); E.scene.add(s); L.push({ s, x: r(), z: -7 + r() * 11, v: 0.012 + r() * 0.014, ph: r() * 6, o: 0.022 + 0.03 * r() }); }
  E.updaters.push(t => { for (const q of L) { const u = (((q.x + t * q.v) % 1) + 1) % 1, x = 12 - u * 34; q.s.position.set(x, hill(x, q.z) + 0.3 + 0.08 * Math.sin(t * 0.3 + q.ph), q.z); q.s.material.opacity = q.o * sm(u / 0.15) * sm((1 - u) / 0.15); } }); }

// ------------------------------------------------------------------ petals: coming down from the crown, and lying in the grass
function petals(E) { const n = 240, r = rng(51), tx = canvas(64, 64, (g) => { g.fillStyle = '#ffffff'; g.beginPath(); g.moveTo(32, 4); g.bezierCurveTo(58, 18, 54, 52, 32, 60); g.bezierCurveTo(10, 52, 6, 18, 32, 4); g.fill(); });
  const mat = new THREE.MeshStandardMaterial({ map: tx, alphaTest: 0.5, side: THREE.DoubleSide, color: grey(0.9), emissive: grey(1), emissiveMap: tx, emissiveIntensity: 0.55, roughness: 0.6 }), im = new THREE.InstancedMesh(new THREE.PlaneGeometry(0.055, 0.055), mat, n); im.frustumCulled = false; E.scene.add(im);
  const L = []; for (let i = 0; i < n; i++) L.push({ a: r() * 6.28, d: (0.5 + r() * 4.6) * TS, per: 9 + r() * 9, ph: r(), sp: 1 + r() * 2.5, sw: 0.25 + r() * 0.45, y0: (2.2 + 3.6 * r()) * TS, dr: 2 + 3.2 * r() });
  const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), Eu = new THREE.Euler(), P = new V3(), Sc = new V3(), ty = hill(TREE[0], TREE[1]);
  E.updaters.push(t => { for (let i = 0; i < n; i++) { const q = L[i], u = ((t / q.per + q.ph) % 1 + 1) % 1, x = TREE[0] + Math.cos(q.a) * q.d - q.dr * u + q.sw * Math.sin(u * 13 + q.a), z = TREE[1] + Math.sin(q.a) * q.d * 0.8 + 0.6 * u + q.sw * Math.cos(u * 11 + q.a), gy = hill(x, z) + 0.03;
      const y = Math.max(gy, ty + q.y0 - (q.y0 + 1.5) * u * 1.15), k = TUNE.petals * sm(u / 0.05) * (1 - sm((u - 0.94) / 0.06)); P.set(x, y, z); Eu.set(u * 9 * q.sp + q.a, u * 7 * q.sp, Math.sin(u * 15) * 0.9); Q.setFromEuler(Eu); Sc.setScalar(k); M.compose(P, Q, Sc); im.setMatrixAt(i, M); }
    im.instanceMatrix.needsUpdate = true; });
  const m2 = 900, lie = new THREE.InstancedMesh(new THREE.PlaneGeometry(0.036, 0.036), mat, m2), r2 = rng(52); lie.frustumCulled = false; for (let i = 0; i < m2; i++) { const a = r2() * 6.28, d = 0.5 + 5 * r2() ** 1.6, x = TREE[0] + Math.cos(a) * d - 1.0, z = TREE[1] + Math.sin(a) * d * 0.8; P.set(x, hill(x, z) + 0.05 + 0.25 * r2(), z); Eu.set(-PI / 2 + (r2() - 0.5) * 1.2, r2() * 6.28, (r2() - 0.5)); Q.setFromEuler(Eu); Sc.setScalar(0.6 + r2() * 0.8); M.compose(P, Q, Sc); lie.setMatrixAt(i, M); } E.scene.add(lie); }

S.night = { dur: LOOP + XF, about: 'the whole wallpaper: the moon, the blossom tree, the resting man; blossoms and grass move in the wind, petals fall, mist drifts, stars twinkle, he breathes',
  async build(E) { clock(E);
    sky(E, { sun: MOON.toArray(), zen: [0.004, 0.004, 0.005], hor: [0.018, 0.018, 0.02], warm: [0.04, 0.04, 0.045], sunCol: [0.8, 0.8, 0.85], cloudCol: [0.035, 0.035, 0.04], cover: 0.2, disc: 0, sunI: 0.07, k: 1, env: 0.55, envSun: 0.15 });
    stars(E); moon(E); await land(E); ridges(E); mist(E);
    const ml = new THREE.DirectionalLight('#ffffff', 2.6), aim = new V3(TREE[0] - 1.0, 1.8, TREE[1]); ml.position.copy(aim).addScaledVector(MOON, 60); ml.target.position.copy(aim); ml.castShadow = true; ml.shadow.mapSize.set(4096, 4096);
    { const c = ml.shadow.camera; c.left = -9; c.right = 9; c.top = 9; c.bottom = -9; c.near = 1; c.far = 130; ml.shadow.bias = -0.0005; ml.shadow.normalBias = 0.03; } E.scene.add(ml, ml.target);
    E.scene.add(new THREE.HemisphereLight('#8a8a92', '#0c0c0e', 0.3)); const fill = new THREE.DirectionalLight('#ffffff', 0.5); fill.position.set(-8, 5, 14); fill.target.position.set(TREE[0], 2.5, TREE[1]); E.scene.add(fill, fill.target);
    const tr = await blossomTree(E); const mn = man(E); petals(E); sparks(E); groundFog(E);
    const near = (x, z) => Math.hypot(x - (TREE[0] - 1.3), (z - TREE[1] - 0.4) * 0.8), sight = (x, z) => { const ax = -5.4, az = 8.6, bx = TREE[0] - 1.1, bz = TREE[1] + 0.2, dx = bx - ax, dz = bz - az, k = clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1); return Math.hypot(x - ax - dx * k, z - az - dz * k) / (0.5 + 1.9 * k) * (k > 0.35 ? 1 : 3); }, place = (x, z) => Math.hypot(x - TREE[0], z - TREE[1]) < 0.62 ? 0 : (near(x, z) < 2.2 || sight(x, z) < 1 ? 0.0 : 0.45 + 0.55 * fbm(x * 0.5, z * 0.5, 3, 4));
    const bw = (im) => { const M = new THREE.Matrix4(); for (let i = 0; i < im.count; i++) { im.getMatrixAt(i, M); M.elements[13] = hill(M.elements[12], M.elements[14]) - 0.01; im.setMatrixAt(i, M); } im.instanceMatrix.needsUpdate = true; };
    bw(lawn(E, (x, z) => Math.hypot(x - TREE[0], z - TREE[1]) < 0.62 ? 0 : (near(x, z) < 1.2 ? 0.25 : 1), { n: 150000, box: [-24, -9, 13, 14.5], seed: 77 }));
    bw(grass(E, place, { n: 30000, box: [-24, -9, 13, 14.5], scale: 1.0, clump: { hk: 1.0, blades: 9 }, seed: 5 }));
    return { tr, mn }; },
  frame(t, c) { const b = Math.sin(t / LOOP * PI * 2), y = hill(-5.4, 8.6) + 0.62;   /* the lens drifts a hand's width and back once a loop: the tree, the man and the hills slide against each other */
    return { p: [-5.4 + 0.16 * b, y + 0.04 * Math.cos(t / LOOP * PI * 2), 8.6], t: [-2.15, y + 2.45, 0], fov: 41, focus: 11, dof: 0, exp: TUNE.exp, vig: 0.42, bloomTh: 0.85, far: 500, ao: 0.6, aoR: 0.35, fill: 0, haze: [18, 0.01, 0.45], hazeCol: [0.02, 0.02, 0.023], skyD: 250 }; } };
/* a close look at the man, for checking only (not in META.order) */
S.man = { dur: 4, about: 'check: the resting man, close', build: S.night.build, frame(t, c) { const y = hill(TREE[0] - 1, 0.1); return { ...S.night.frame(t, c), p: [TREE[0] - 3.2, y + 0.85, 3.0], t: [TREE[0] - 1.05, y + 0.5, 0.15], fov: 30, focus: 4, vig: 0.2 }; } };
S.moon = { dur: 2, about: 'check: the moon and the far mountains', build: S.night.build, frame(t, c) { const r = S.night.frame(9, c), P = new V3(...r.p), M2 = P.clone().addScaledVector(MOON, 100); return { ...r, t: [M2.x, M2.y - 14, M2.z], fov: 22, vig: 0.1 }; } };
