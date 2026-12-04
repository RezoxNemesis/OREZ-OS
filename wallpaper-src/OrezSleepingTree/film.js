// @engine codescape
// OREZ live wallpaper — "Sleeping Under the Tree", after the OREZ ink wallpaper of the same name: black and white, a full moon, one old blossom tree
// on a slope, a man resting against its trunk, petals coming down, mist in the valley. A still lens that breathes. Every shape, light and motion is code.
// Made to loop: draw LOOP + XF seconds, then cross-fade the last XF seconds over the first XF. Motions with a set period (breathing, the lens) divide LOOP.
import { THREE, V3, clamp, lerp, sm, rng } from './engine.js';
import { sky, grass, hills, clock, T } from './nature.js';
export const LOOP = 20, XF = 4;
export const META = { name: 'OrezSleepingTree', width: 2560, height: 1440, fps: 30, order: ['night'] };
export const S = {};
export const TUNE = { exp: 1.0, moon: 1.5, petals: 1.0, mist: 1.0, glow: 0.42 };
const browser = typeof document !== 'undefined', PI = Math.PI;
const MOON = new V3(0.095, 0.356, -1).normalize(), TREE = [2.6, 0];
/* the land: a slope rising to the right, a low mound under the tree, falling away behind into a valley */
const hill = (x, z) => 0.085 * x + 0.9 * Math.exp(-((x - TREE[0]) ** 2 + (z - TREE[1]) ** 2) / 40) + 0.06 * Math.sin(x * 0.9 + 1.3) * Math.sin(z * 0.7) - 0.35 * sm((-z - 7) / 14) * (-z - 7) - 0.02 * Math.max(0, -x - 6) ** 1.5;
const grey = (v) => new THREE.Color(v, v, v);
function canvas(w, h, draw) { if (!browser) return null; const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h); const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t; }
const glowTex = (stops) => canvas(128, 128, (g) => { const gr = g.createRadialGradient(64, 64, 0, 64, 64, 64); for (const [a, col] of stops) gr.addColorStop(a, col); g.fillStyle = gr; g.fillRect(0, 0, 128, 128); });
function taper(curve, r0, r1, seg, rad, mat, gn = 0, seed = 0) { const pos = [], idx = [], uv = [], fr = curve.computeFrenetFrames(seg, false);
  for (let i = 0; i <= seg; i++) { const u = i / seg, P = curve.getPointAt(u), N = fr.normals[i], B = fr.binormals[i], r = lerp(r0, r1, Math.pow(u, 0.75));
    for (let j = 0; j <= rad; j++) { const a = j / rad * PI * 2, wob = 1 + gn * (0.16 * Math.sin(a * 3 + u * 9 + seed) + 0.09 * Math.sin(a * 7 - u * 15 + seed * 2)); pos.push(P.x + r * wob * (Math.cos(a) * N.x + Math.sin(a) * B.x), P.y + r * wob * (Math.cos(a) * N.y + Math.sin(a) * B.y), P.z + r * wob * (Math.cos(a) * N.z + Math.sin(a) * B.z)); uv.push(j / rad * 2, u * curve.getLength() * 1.2); } }
  for (let i = 0; i < seg; i++) for (let j = 0; j < rad; j++) { const a = i * (rad + 1) + j, b = a + rad + 1; idx.push(a, b, a + 1, a + 1, b, b + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); const m = new THREE.Mesh(g, mat); m.castShadow = m.receiveShadow = true; return m; }

// ------------------------------------------------------------------ the old blossom tree
async function blossomTree(E) { const G = new THREE.Group(), r = rng(17); G.position.set(TREE[0], hill(TREE[0], TREE[1]) - 0.08, TREE[1]); E.scene.add(G);
  let bh = null; if (browser) { bh = await new THREE.TextureLoader().loadAsync(new URL('./tex/bark_h.jpg', import.meta.url).href); bh.wrapS = bh.wrapT = THREE.RepeatWrapping; bh.colorSpace = THREE.NoColorSpace; }
  const bark = new THREE.MeshStandardMaterial({ color: grey(0.075), roughness: 0.92, bumpMap: bh, bumpScale: 5 }), anchors = [];
  const C = (pts) => new THREE.CatmullRomCurve3(pts);
  // the trunk: thick, twisting, leaning a little to the right; roots running into the earth
  const top = new V3(0.25, 2.5, 0); G.add(taper(C([new V3(0, -0.4, 0), new V3(-0.1, 0.6, 0.06), new V3(0.16, 1.5, -0.05), top]), 0.66, 0.4, 26, 18, bark, 1, 3));
  for (let i = 0; i < 8; i++) { const a = i / 8 * 6.28 + r() * 0.5, d = new V3(Math.cos(a), 0, Math.sin(a)), L = 1.3 + r() * 1.3; G.add(taper(C([new V3(0, 0.95, 0).addScaledVector(d, 0.3), new V3(0, 0.3, 0).addScaledVector(d, 0.72), new V3(0, -0.12, 0).addScaledVector(d, L)]), 0.26, 0.05, 10, 8, bark, 1, i)); }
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
  const limbs = [[-1, 0.26, 0.12, 4.9, 0.27], [-0.8, 0.55, -0.45, 3.9, 0.22], [-0.25, 0.9, 0.35, 3.3, 0.22], [0.75, 0.55, 0.3, 3.7, 0.24], [0.5, 0.75, -0.55, 3.4, 0.2], [0.95, 0.3, -0.1, 3.6, 0.2], [-0.5, 0.45, 0.75, 3.2, 0.19]];
  limbs.forEach((l, i) => branch(top.clone().add(new V3(0, -0.5 * (i % 3) * 0.5, 0)), new V3(l[0], l[1], l[2]).normalize(), l[3], l[4], 3, i + 1));
  // the blossoms: clusters of small five-petal flowers, white, catching the moon
  const ftex = canvas(256, 128, (g) => { for (let v = 0; v < 2; v++) { g.save(); g.translate(64 + v * 128, 64); for (let p = 0; p < 5; p++) { g.rotate(PI * 2 / 5); const gr = g.createRadialGradient(0, -30, 2, 0, -30, 34); gr.addColorStop(0, '#ffffff'); gr.addColorStop(1, v ? '#d4d4d8' : '#e9e9ec'); g.fillStyle = gr; g.beginPath(); g.moveTo(0, -6); g.bezierCurveTo(26, -22, 22, -56, 0, -58); g.bezierCurveTo(-22, -56, -26, -22, 0, -6); g.fill(); } g.fillStyle = '#8d8d92'; g.beginPath(); g.arc(0, 0, 7, 0, 7); g.fill(); g.restore(); } });
  const fm = new THREE.MeshStandardMaterial({ map: ftex, alphaTest: 0.45, side: THREE.DoubleSide, roughness: 0.6, color: grey(0.9), emissive: grey(1), emissiveMap: ftex, emissiveIntensity: TUNE.glow });
  const sway = (sh) => { sh.uniforms.uT = T; sh.vertexShader = 'uniform float uT; attribute float aHalf; varying float vHalf;\n' + sh.vertexShader.replace('#include <begin_vertex>', `#include <begin_vertex>
      vHalf = aHalf; vec3 ip = vec3(instanceMatrix[3][0], instanceMatrix[3][1], instanceMatrix[3][2]); float w = sin(uT * 1.6 + ip.x * 0.9 + ip.z * 0.6) * 0.6 + sin(uT * 3.1 + ip.y * 1.7 + ip.x * 2.3) * 0.4;
      transformed += vec3(w * 0.03, w * 0.012, cos(uT * 1.3 + ip.z * 1.1) * 0.02);`);
    sh.fragmentShader = 'varying float vHalf;\n' + sh.fragmentShader.replace('#include <map_fragment>', `vec4 sampledDiffuseColor = texture2D(map, vec2(vMapUv.x * 0.5 + vHalf, vMapUv.y)); diffuseColor *= sampledDiffuseColor;`).replace('#include <emissivemap_fragment>', `totalEmissiveRadiance *= texture2D(map, vec2(vMapUv.x * 0.5 + vHalf, vMapUv.y)).rgb;`); };
  fm.onBeforeCompile = sway; const dm = new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking, map: ftex, alphaTest: 0.45 });
  const per = 13, n = anchors.length * per, geo = new THREE.PlaneGeometry(0.15, 0.15), im = new THREE.InstancedMesh(geo, fm, n); im.frustumCulled = false; im.castShadow = true; im.customDepthMaterial = dm;
  const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), P = new V3(), Sc = new V3(), half = new Float32Array(n), col = new THREE.Color(); let k = 0;
  for (const [a, d] of anchors) for (let j = 0; j < per; j++) { const u = new V3(r() * 2 - 1, r() * 2 - 0.7, r() * 2 - 1).normalize(), R = (d === 0 ? 0.3 : 0.2) * Math.cbrt(r()); P.copy(a).addScaledVector(u, R);
    Q.setFromUnitVectors(new V3(0, 0, 1), u.clone().add(new V3(0, 0.4, 0.5)).normalize()); Q.multiply(new THREE.Quaternion().setFromAxisAngle(new V3(0, 0, 1), r() * 6.28)); const s = 0.7 + r() * 0.8; Sc.set(s, s, s); M.compose(P, Q, Sc); im.setMatrixAt(k, M); const v = 0.72 + 0.28 * r(); im.setColorAt(k, col.setRGB(v, v, v)); half[k++] = r() < 0.5 ? 0 : 0.5; }
  geo.setAttribute('aHalf', new THREE.InstancedBufferAttribute(half, 1)); G.add(im); return { G, n: k, anchors: anchors.length }; }

// ------------------------------------------------------------------ the man resting against the trunk (seen small, from his right side)
function man(E) { const G = new THREE.Group(), cloth = new THREE.MeshStandardMaterial({ color: grey(0.045), roughness: 0.85 }), cloak = new THREE.MeshStandardMaterial({ color: grey(0.03), roughness: 0.9, side: THREE.DoubleSide }), skin = new THREE.MeshStandardMaterial({ color: grey(0.42), roughness: 0.7 }), hair = new THREE.MeshStandardMaterial({ color: grey(0.02), roughness: 0.6 });
  const limb = (a, b, r0, r1, m = cloth) => { const d = new V3().subVectors(b, a), L = d.length(), g = new THREE.CylinderGeometry(r1, r0, L, 14, 1), me = new THREE.Mesh(g, m); me.position.copy(a).addScaledVector(d, 0.5); me.quaternion.setFromUnitVectors(new V3(0, 1, 0), d.normalize()); me.castShadow = true; G.add(me); for (const [p, rr] of [[a, r0], [b, r1]]) { const s = new THREE.Mesh(new THREE.SphereGeometry(rr, 14, 10), m); s.position.copy(p); s.castShadow = true; G.add(s); } return me; };
  // he sits on the ground, his back against the trunk (at +x), legs out to -x; z is toward the lens
  const hip = new V3(-0.42, 0.13, 0), chest = new V3(-0.1, 0.52, 0), neck = new V3(0.0, 0.7, 0), head = new V3(0.07, 0.86, 0);
  const torso = new THREE.Group(); G.add(torso); { const d = new V3().subVectors(chest, hip), L = d.length(), g = new THREE.CylinderGeometry(0.17, 0.15, L, 18, 1), me = new THREE.Mesh(g, cloth); me.scale.z = 1.25; me.position.copy(hip).addScaledVector(d, 0.5); me.quaternion.setFromUnitVectors(new V3(0, 1, 0), d.clone().normalize()); me.castShadow = true; torso.add(me);
    const sh = new THREE.Mesh(new THREE.SphereGeometry(0.175, 18, 12), cloth); sh.scale.set(1, 0.85, 1.42); sh.position.copy(chest); sh.castShadow = true; torso.add(sh); const hp = new THREE.Mesh(new THREE.SphereGeometry(0.16, 16, 10), cloth); hp.scale.set(1.1, 0.8, 1.3); hp.position.copy(hip); hp.castShadow = true; torso.add(hp); }
  limb(chest.clone().lerp(neck, 0.5), neck, 0.055, 0.05, skin); const hd = new THREE.Group(); hd.position.copy(head); hd.rotation.z = 0.5; G.add(hd);   /* the face lifted to the moon */
  { const s = new THREE.Mesh(new THREE.SphereGeometry(0.105, 24, 18), skin); s.scale.set(0.95, 1.12, 0.9); s.castShadow = true; hd.add(s); const jaw = new THREE.Mesh(new THREE.SphereGeometry(0.07, 16, 12), skin); jaw.position.set(-0.035, -0.06, 0); jaw.scale.set(1, 1, 0.95); hd.add(jaw); const nose = new THREE.Mesh(new THREE.ConeGeometry(0.018, 0.05, 8), skin); nose.position.set(-0.105, -0.005, 0); nose.rotation.z = PI / 2 + 0.3; hd.add(nose);
    const cap = new THREE.Mesh(new THREE.SphereGeometry(0.115, 24, 16, 0, PI * 2, 0, PI * 0.62), hair); cap.position.set(0.012, 0.012, 0); cap.rotation.z = -0.35; cap.scale.set(1, 1.1, 0.98); cap.castShadow = true; hd.add(cap); const r = rng(5);
    for (let i = 0; i < 16; i++) { const a = r() * 6.28, e = 0.35 + r() * 1.0, sp = new THREE.Mesh(new THREE.ConeGeometry(0.03 + r() * 0.012, 0.05 + r() * 0.035, 6), hair), d = new V3(Math.cos(a) * Math.cos(e) * 0.8 + 0.25, Math.sin(e), Math.sin(a) * Math.cos(e) * 0.8).normalize(); sp.position.copy(d).multiplyScalar(0.105).add(new V3(0.012, 0.02, 0)); sp.quaternion.setFromUnitVectors(new V3(0, 1, 0), d.clone().add(new V3(-0.25, 0.2, 0)).normalize()); hd.add(sp); } }
  // legs: the far one straight, the near one a little bent; boots
  for (const [z, kn, ft] of [[-0.09, new V3(-0.9, 0.13, -0.1), new V3(-1.36, 0.1, -0.12)], [0.1, new V3(-0.86, 0.3, 0.12), new V3(-1.22, 0.09, 0.15)]]) { const h = new V3(hip.x, hip.y, z); limb(h, kn, 0.085, 0.07); limb(kn, ft, 0.068, 0.052); const boot = new THREE.Mesh(new THREE.BoxGeometry(0.1, 0.2, 0.09), cloak); boot.position.copy(ft).add(new V3(-0.03, 0.07, 0)); boot.rotation.z = 0.25; boot.castShadow = true; G.add(boot); }
  // arms: hands resting on the belly
  for (const z of [-0.2, 0.2]) { const s = new V3(chest.x + 0.01, chest.y + 0.05, z * 1.08), el = new V3(-0.3, 0.3, z * 1.25), ha = new V3(-0.43, 0.33, z * 0.25); limb(s, el, 0.055, 0.048); limb(el, ha, 0.046, 0.038); const hnd = new THREE.Mesh(new THREE.SphereGeometry(0.042, 12, 10), skin); hnd.scale.set(1.2, 0.7, 1); hnd.position.copy(ha); G.add(hnd); }
  // the cloak: a collar round the neck and a sheet from the shoulders down his near side to the ground, with the ring mark
  { const col = new THREE.Mesh(new THREE.TorusGeometry(0.1, 0.045, 10, 20), cloak); col.position.copy(neck).add(new V3(-0.02, -0.03, 0)); col.rotation.set(PI / 2, 0.35, 0); col.scale.set(1, 1.3, 1); G.add(col);
    const g = new THREE.PlaneGeometry(0.75, 0.62, 12, 8), p = g.attributes.position; for (let i = 0; i < p.count; i++) { const u = p.getX(i) / 0.75 + 0.5, v = p.getY(i) / 0.62 + 0.5; p.setXYZ(i, lerp(-0.6, 0.02, u) + 0.2 * (1 - v) * (u - 0.3), lerp(0.02, 0.2 + 0.42 * u, v), 0.245 + 0.05 * (1 - v) + 0.02 * Math.sin(u * 9) * (1 - v)); } g.computeVertexNormals(); const sheet = new THREE.Mesh(g, cloak); sheet.castShadow = true; G.add(sheet);
    const ring = new THREE.Mesh(new THREE.TorusGeometry(0.062, 0.011, 8, 32), new THREE.MeshStandardMaterial({ color: grey(0.9), emissive: grey(1), emissiveIntensity: 0.5, roughness: 0.5 })); ring.position.set(-0.17, 0.42, 0.262); G.add(ring); }
  const gx = TREE[0] - 0.62, gz = TREE[1] + 0.12; G.position.set(gx, hill(gx - 0.4, gz) + 0.02, gz); G.rotation.z = Math.atan(0.085 + 0.02); G.scale.setScalar(1.12); E.scene.add(G);
  const key = new THREE.SpotLight('#ffffff', 26, 9, 0.5, 0.7, 1.6); key.position.set(gx - 3.2, G.position.y + 2.2, gz + 4.2); key.target.position.set(gx - 0.2, G.position.y + 0.4, gz); E.scene.add(key, key.target);
  const glow = new THREE.Sprite(new THREE.SpriteMaterial({ map: glowTex([[0, 'rgba(255,255,255,0.5)'], [0.4, 'rgba(255,255,255,0.16)'], [1, 'rgba(255,255,255,0)']]), blending: THREE.AdditiveBlending, depthWrite: false, opacity: 0.22, fog: false })); glow.scale.set(13, 5.5, 1); glow.position.set(gx + 1.2, G.position.y + 1.0, gz - 5); E.scene.add(glow);
  E.updaters.push(t => { const b = Math.sin(t * PI * 2 / 4); torso.scale.set(1 + 0.012 * b, 1 + 0.008 * b, 1 + 0.015 * b); hd.position.y = head.y + 0.004 * b; }); return G; }

// ------------------------------------------------------------------ sky things
function moon(E) { const tx = canvas(1024, 1024, (g, w) => { const r = rng(8), c = w / 2; g.clearRect(0, 0, w, w); g.save(); g.beginPath(); g.arc(c, c, c - 6, 0, 7); g.clip();
      const b = g.createRadialGradient(c - 60, c - 60, 40, c, c, c); b.addColorStop(0, '#f4f4f6'); b.addColorStop(0.75, '#dedee2'); b.addColorStop(1, '#b9b9c0'); g.fillStyle = b; g.fillRect(0, 0, w, w);
      const blob = (x, y, R, a) => { for (let k = 0; k < 9; k++) { const xx = x + (r() - 0.5) * R * 1.1, yy = y + (r() - 0.5) * R * 0.9, rr = R * (0.35 + r() * 0.5), gr = g.createRadialGradient(xx, yy, 0, xx, yy, rr); gr.addColorStop(0, `rgba(84,86,96,${a * 1.25})`); gr.addColorStop(0.82, `rgba(84,86,96,${a * 0.9})`); gr.addColorStop(1, 'rgba(92,94,104,0)'); g.fillStyle = gr; g.beginPath(); g.arc(xx, yy, rr, 0, 7); g.fill(); } };
      blob(330, 330, 190, 0.34); blob(560, 300, 120, 0.36); blob(660, 420, 130, 0.34); blob(250, 520, 170, 0.28); blob(600, 560, 90, 0.26); blob(430, 470, 80, 0.2); blob(730, 300, 60, 0.3);   /* the seas */
      for (let i = 0; i < 260; i++) { const a = r() * 6.28, d = Math.sqrt(r()) * (c - 20), x = c + Math.cos(a) * d, y = c + Math.sin(a) * d, R = 3 + r() * r() * 26; g.strokeStyle = `rgba(255,255,255,${0.18 + r() * 0.25})`; g.lineWidth = 1 + R * 0.08; g.beginPath(); g.arc(x, y, R, 0, 7); g.stroke(); g.fillStyle = `rgba(110,112,122,${0.08 + r() * 0.12})`; g.beginPath(); g.arc(x + R * 0.12, y + R * 0.12, R * 0.85, 0, 7); g.fill(); }
      g.translate(470, 820); for (let i = 0; i < 34; i++) { g.rotate(6.28 / 34 + r() * 0.1); g.strokeStyle = 'rgba(255,255,255,0.22)'; g.lineWidth = 2 + r() * 3; g.beginPath(); g.moveTo(14, 0); g.lineTo(120 + r() * 240, 0); g.stroke(); } g.fillStyle = 'rgba(255,255,255,0.8)'; g.beginPath(); g.arc(0, 0, 16, 0, 7); g.fill(); g.restore(); });
  const m = new THREE.Mesh(new THREE.CircleGeometry(21, 96), new THREE.MeshBasicMaterial({ map: tx, transparent: true, color: grey(TUNE.moon), fog: false, depthWrite: false })); m.frustumCulled = false; m.renderOrder = -8; E.scene.add(m);
  const halo = new THREE.Sprite(new THREE.SpriteMaterial({ map: glowTex([[0, 'rgba(255,255,255,0.26)'], [0.14, 'rgba(255,255,255,0.09)'], [0.45, 'rgba(255,255,255,0.025)'], [1, 'rgba(255,255,255,0)']]), blending: THREE.AdditiveBlending, depthWrite: false, fog: false })); halo.scale.set(120, 120, 1); halo.renderOrder = -9; E.scene.add(halo);
  E.updaters.push(() => { if (E.cam) { m.position.copy(E.cam.position).addScaledVector(MOON, 262); m.lookAt(E.cam.position); halo.position.copy(E.cam.position).addScaledVector(MOON, 268); } }); return m; }
function stars(E) { const n = 1300, r = rng(12), pos = new Float32Array(n * 3), a = new Float32Array(n * 3); for (let i = 0; i < n; i++) { const th = r() * 6.2832, y = 0.02 + 0.98 * r() ** 1.2, q = Math.sqrt(1 - y * y); pos[i * 3] = Math.cos(th) * q * 285; pos[i * 3 + 1] = y * 285; pos[i * 3 + 2] = Math.sin(th) * q * 285; a[i * 3] = 1.8 + 4.5 * r() ** 4; a[i * 3 + 1] = r() * 6.28; a[i * 3 + 2] = 0.5 + 2.0 * r(); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setAttribute('aS', new THREE.BufferAttribute(a, 3));
  const m = new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, uniforms: { uT: T, uPx: { value: 1 } },
    vertexShader: `attribute vec3 aS; uniform float uT, uPx; varying float vA; void main(){ vA = (0.5 + 0.5 * sin(uT * aS.z + aS.y)) * smoothstep(0.0, 0.15, normalize(position).y); gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); gl_PointSize = aS.x * uPx; }`,
    fragmentShader: `varying float vA; void main(){ float d = length(gl_PointCoord - 0.5); float k = smoothstep(0.5, 0.0, d); gl_FragColor = vec4(vec3(2.6) * k * k * vA, 1.0); }` });
  const P = new THREE.Points(g, m); P.frustumCulled = false; P.renderOrder = -9; E.scene.add(P); E.updaters.push(() => { if (E.cam) P.position.copy(E.cam.position); m.uniforms.uPx.value = (E.H || META.height) / 1080; }); }

// ------------------------------------------------------------------ the ground, the far ridges, the mist
function land(E) { const g = new THREE.PlaneGeometry(160, 120, 240, 180); g.rotateX(-PI / 2); const p = g.attributes.position, col = new Float32Array(p.count * 3), r = rng(4);
  for (let i = 0; i < p.count; i++) { const x = p.getX(i), z = p.getZ(i); p.setY(i, hill(x, z)); const v = 0.016 * (0.8 + 0.5 * r()); col[i * 3] = col[i * 3 + 1] = col[i * 3 + 2] = v; }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3)); g.computeVertexNormals(); const m = new THREE.Mesh(g, new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 1 })); m.receiveShadow = true; E.scene.add(m); }
function ridges(E) { const r = rng(23); for (const [z, y0, h, v] of [[-46, -3.5, 6, 0.014], [-74, -3.5, 9, 0.026], [-108, -4, 13, 0.042], [-150, -4, 17, 0.06]]) { const N = 220, pos = [], idx = [], ph = [r() * 6, r() * 6, r() * 6, r() * 6];
    for (let i = 0; i <= N; i++) { const x = -260 + 520 * i / N, hh = h * (0.35 + 0.4 * Math.sin(x * 0.011 + ph[0]) ** 2 + 0.2 * Math.sin(x * 0.027 + ph[1]) ** 2 + 0.08 * Math.sin(x * 0.07 + ph[2]) + 0.04 * Math.sin(x * 0.19 + ph[3])); pos.push(x, y0 - 6, z, x, y0 + hh, z); if (i < N) { const j = i * 2; idx.push(j, j + 1, j + 2, j + 1, j + 3, j + 2); } }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(idx); const m = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ color: grey(v), side: THREE.DoubleSide, fog: false })); m.frustumCulled = false; E.scene.add(m); } }
function mist(E) { const tx = glowTex([[0, 'rgba(255,255,255,0.5)'], [0.5, 'rgba(255,255,255,0.15)'], [1, 'rgba(255,255,255,0)']]), r = rng(61), L = [];
  for (let i = 0; i < 34; i++) { const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: tx, blending: THREE.AdditiveBlending, depthWrite: false, opacity: 0.05, fog: false })); const far = r(), w = lerp(26, 90, far) * (0.7 + r() * 0.6); s.scale.set(w, w * (0.14 + 0.1 * r()), 1); E.scene.add(s); L.push({ s, x: r(), z: lerp(-30, -140, far), y: lerp(-2.5, 1.5, far) + r() * 3.5, v: (0.004 + r() * 0.006) * (r() < 0.5 ? 1 : -1), ph: r() * 6, far, o: 0.06 + 0.07 * r() }); }
  E.updaters.push(t => { for (const q of L) { const u = (((q.x + t * q.v) % 1) + 1) % 1, W = lerp(120, 380, q.far); q.s.position.set((u - 0.5) * W, q.y + 0.25 * Math.sin(t * 0.2 + q.ph), q.z); q.s.material.opacity = q.o * TUNE.mist * sm(u / 0.15) * sm((1 - u) / 0.15); } }); }

// ------------------------------------------------------------------ petals: coming down from the crown, and lying in the grass
function petals(E) { const n = 120, r = rng(51), tx = canvas(64, 64, (g) => { g.fillStyle = '#ffffff'; g.beginPath(); g.moveTo(32, 4); g.bezierCurveTo(58, 18, 54, 52, 32, 60); g.bezierCurveTo(10, 52, 6, 18, 32, 4); g.fill(); });
  const mat = new THREE.MeshStandardMaterial({ map: tx, alphaTest: 0.5, side: THREE.DoubleSide, color: grey(0.9), emissive: grey(1), emissiveMap: tx, emissiveIntensity: 0.55, roughness: 0.6 }), im = new THREE.InstancedMesh(new THREE.PlaneGeometry(0.055, 0.055), mat, n); im.frustumCulled = false; E.scene.add(im);
  const L = []; for (let i = 0; i < n; i++) L.push({ a: r() * 6.28, d: 0.5 + r() * 4.6, per: 10 + r() * 10, ph: r(), sp: 1 + r() * 2.5, sw: 0.3 + r() * 0.6, y0: 2.2 + 3.6 * r(), dr: 2.5 + 4 * r() });
  const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), Eu = new THREE.Euler(), P = new V3(), Sc = new V3(), ty = hill(TREE[0], TREE[1]);
  E.updaters.push(t => { for (let i = 0; i < n; i++) { const q = L[i], u = ((t / q.per + q.ph) % 1 + 1) % 1, x = TREE[0] + Math.cos(q.a) * q.d - q.dr * u + q.sw * Math.sin(u * 13 + q.a), z = TREE[1] + Math.sin(q.a) * q.d * 0.8 + 0.6 * u + q.sw * Math.cos(u * 11 + q.a), gy = hill(x, z) + 0.03;
      const y = Math.max(gy, ty + q.y0 - (q.y0 + 1.5) * u * 1.15), k = TUNE.petals * sm(u / 0.05) * (1 - sm((u - 0.94) / 0.06)); P.set(x, y, z); Eu.set(u * 9 * q.sp + q.a, u * 7 * q.sp, Math.sin(u * 15) * 0.9); Q.setFromEuler(Eu); Sc.setScalar(k); M.compose(P, Q, Sc); im.setMatrixAt(i, M); }
    im.instanceMatrix.needsUpdate = true; });
  const m2 = 900, lie = new THREE.InstancedMesh(new THREE.PlaneGeometry(0.036, 0.036), mat, m2), r2 = rng(52); lie.frustumCulled = false; for (let i = 0; i < m2; i++) { const a = r2() * 6.28, d = 0.6 + 7 * r2() ** 1.6, x = TREE[0] + Math.cos(a) * d - 1.2, z = TREE[1] + Math.sin(a) * d * 0.8; P.set(x, hill(x, z) + 0.05 + 0.25 * r2(), z); Eu.set(-PI / 2 + (r2() - 0.5) * 1.2, r2() * 6.28, (r2() - 0.5)); Q.setFromEuler(Eu); Sc.setScalar(0.6 + r2() * 0.8); M.compose(P, Q, Sc); lie.setMatrixAt(i, M); } E.scene.add(lie); }

S.night = { dur: LOOP + XF, about: 'the whole wallpaper: the moon, the blossom tree, the resting man; blossoms and grass move in the wind, petals fall, mist drifts, stars twinkle, he breathes',
  async build(E) { clock(E);
    sky(E, { sun: MOON.toArray(), zen: [0.004, 0.004, 0.005], hor: [0.018, 0.018, 0.02], warm: [0.04, 0.04, 0.045], sunCol: [0.8, 0.8, 0.85], cloudCol: [0.035, 0.035, 0.04], cover: 0.2, disc: 0, sunI: 0.07, k: 1, env: 0.55, envSun: 0.15 });
    stars(E); moon(E); land(E); ridges(E); mist(E);
    const ml = new THREE.DirectionalLight('#ffffff', 2.6), aim = new V3(TREE[0] - 1.0, 2.5, TREE[1]); ml.position.copy(aim).addScaledVector(MOON, 60); ml.target.position.copy(aim); ml.castShadow = true; ml.shadow.mapSize.set(4096, 4096);
    { const c = ml.shadow.camera; c.left = -13; c.right = 13; c.top = 13; c.bottom = -13; c.near = 1; c.far = 130; ml.shadow.bias = -0.0005; ml.shadow.normalBias = 0.03; } E.scene.add(ml, ml.target);
    E.scene.add(new THREE.HemisphereLight('#8a8a92', '#0c0c0e', 0.3)); const fill = new THREE.DirectionalLight('#ffffff', 0.5); fill.position.set(-8, 5, 14); fill.target.position.set(TREE[0], 2.5, TREE[1]); E.scene.add(fill, fill.target);
    const tr = await blossomTree(E); man(E); petals(E);
    const place = (x, z) => Math.hypot(x - TREE[0], z - TREE[1]) < 0.75 ? 0 : (Math.hypot(x - (TREE[0] - 1.5), (z - TREE[1] - 0.5) * 0.8) < 1.7 ? 0.03 : 0.5 + 0.5 * Math.sin(x * 0.8) * Math.sin(z * 1.1));
    const gr = grass(E, place, { n: 90000, box: [-22, -9, 13, 14.5], scale: 0.8, clump: { hk: 0.85, blades: 10 }, seed: 5 });
    { const M = new THREE.Matrix4(); for (let i = 0; i < gr.count; i++) { gr.getMatrixAt(i, M); M.elements[13] = hill(M.elements[12], M.elements[14]) - 0.01; gr.setMatrixAt(i, M); } gr.instanceMatrix.needsUpdate = true; const c = gr.geometry.attributes.color; for (let i = 0; i < c.count; i++) { const v = (0.3 * c.getX(i) + 0.59 * c.getY(i) + 0.11 * c.getZ(i)) * 0.9; c.setXYZ(i, v, v, v); } c.needsUpdate = true; }
    return { tr }; },
  frame(t, c) { const b = Math.sin(t / LOOP * PI * 2), y = hill(-8.5, 12.5) + 0.75;
    return { p: [-8.5 + 0.05 * b, y + 0.02 * Math.cos(t / LOOP * PI * 2), 12.5], t: [-3.4, y + 3.55, 0], fov: 41, focus: 16, dof: 0, exp: TUNE.exp, vig: 0.42, bloomTh: 0.85, far: 500, ao: 0.6, aoR: 0.35, fill: 0, haze: [18, 0.01, 0.45], hazeCol: [0.02, 0.02, 0.023], skyD: 250 }; } };
/* a close look at the man, for checking only (not in META.order) */
S.man = { dur: 4, about: 'check: the resting man, close', build: S.night.build, frame(t, c) { const y = hill(TREE[0] - 1, 0.1); return { ...S.night.frame(t, c), p: [TREE[0] - 3.6, y + 0.9, 3.6], t: [TREE[0] - 1.0, y + 0.55, 0.1], fov: 30, focus: 4.5, vig: 0.2 }; } };
