// Draws the scene from tests/cena_mapa.py (the Clearview City around the Encontro, the Encontro and the displayed
// cars) with three.js into PNGs: an overview from above the mall lot, the view of a player arriving on the spawn,
// and a plan view; with a wider scene (cena_mapa.py ... 1600), VISTAS=cidade draws the city seen from behind the
// Encontro; VISTAS=vitrine,vitrine_porta,vitrine_dentro,vitrine_placa,vitrine_cima draw the Vitrine VIP (the glass shop of the VIP cars). Parts
// are boxes/cylinders/balls/wedges of their real size, colour and place (meshes show as their bounding box); shiny
// parts (Reflectance >= 0.3: the chrome and gold VIP paint) get a highlight, and the text of a SurfaceGui is drawn on
// its face.
//   [VISTAS=name,name] node tests/render_mapa.js <scene.json> <output folder>
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const [cena, destino] = process.argv.slice(2);
if (!destino) { console.error('usage: node tests/render_mapa.js <scene.json> <output folder>'); process.exit(2); }
const THREE = path.resolve(__dirname, '../../roblox-fazenda-amiga/tests/three.module.js');
const W = 800, H = 450;

const PAGINA = `<!doctype html><html><head><meta charset="utf-8"><style>html,body{margin:0;background:#9cc4e8}canvas{display:block}</style></head>
<body><script type="module">
import * as T from '/three.module.js';
const cena = await (await fetch('/cena.json')).json();
const [cx, cy, cz] = cena.centro;
const r = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
r.setPixelRatio(2); r.setSize(${W}, ${H});
r.shadowMap.enabled = true; r.shadowMap.type = T.PCFSoftShadowMap;
r.outputColorSpace = T.SRGBColorSpace;
document.body.appendChild(r.domElement);
const s = new T.Scene();
s.background = new T.Color(0x9cc4e8);
s.fog = new T.Fog(0xb9d3ea, 500, 1400);
s.add(new T.HemisphereLight(0xdfefff, 0x8a7d6a, 1.4));
const sol = new T.DirectionalLight(0xfff2dd, 2.2);
sol.position.set(cx + 260, cy + 420, cz + 180); sol.target.position.set(cx, cy, cz);
sol.castShadow = true; sol.shadow.mapSize.set(4096, 4096);
const meia = Math.max(420, ...cena.mapa.map((p) => Math.max(Math.abs(p.cf[0] - cx), Math.abs(p.cf[2] - cz))));
Object.assign(sol.shadow.camera, { left: -meia, right: meia, top: meia, bottom: -meia, near: 10, far: 1500 + meia * 2 });
sol.shadow.bias = -0.0006;
s.add(sol, sol.target);
// the ground the city stands on (Terrain is empty; the map has its own ground parts, this is only the horizon)
const chao = new T.Mesh(new T.PlaneGeometry(6000, 6000), new T.MeshLambertMaterial({ color: 0x7d8a6a }));
chao.rotation.x = -Math.PI / 2; chao.position.set(cx, cy - 6, cz); chao.receiveShadow = true; s.add(chao);

const caixa = new T.BoxGeometry(1, 1, 1);
const cilindro = new T.CylinderGeometry(0.5, 0.5, 1, 24); cilindro.rotateZ(Math.PI / 2); // Roblox cylinders lie on X
const bola = new T.SphereGeometry(0.5, 20, 14);
const cunha = (() => { // Roblox wedge: slope rising from front (-Z... +Z) to the back top edge
  const g = new T.BufferGeometry();
  const v = [[-.5,-.5,-.5],[.5,-.5,-.5],[.5,-.5,.5],[-.5,-.5,.5],[-.5,.5,.5],[.5,.5,.5]];
  const f = [[0,2,1],[0,3,2],[3,4,5],[3,5,2],[0,1,5],[0,5,4],[0,4,3],[1,2,5]];
  const pos = []; for (const t of f) for (const i of t) pos.push(...v[i]);
  g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.computeVertexNormals(); return g; })();
const GEO = { Block: caixa, Cylinder: cilindro, Ball: bola, WedgePart: cunha };
const mats = new Map();
function mat(c, t, neon) {
  const k = c.join(',') + '|' + t + '|' + neon;
  if (!mats.has(k)) {
    const cor = new T.Color().setRGB(c[0] / 255, c[1] / 255, c[2] / 255, T.SRGBColorSpace);
    const m = new T.MeshLambertMaterial({ color: cor, transparent: t > 0.01, opacity: 1 - t, emissive: neon ? cor : 0x000000 });
    mats.set(k, m);
  }
  return mats.get(k);
}
const brilhos = new Map();
function brilho(c, rf) { // chrome / gold paint: a shiny material instead of the matte one
  const k = c.join(',') + '|' + rf;
  if (!brilhos.has(k)) {
    const cor = new T.Color().setRGB(c[0] / 255, c[1] / 255, c[2] / 255, T.SRGBColorSpace);
    brilhos.set(k, new T.MeshPhongMaterial({ color: cor, specular: new T.Color(0xffffff).multiplyScalar(rf), shininess: 30 + 120 * rf }));
  }
  return brilhos.get(k);
}
// the SurfaceGui text on one face of a box: the face's own colour behind, the lines top to bottom, scaled to fit;
// a line that starts with the Robux glyph (U+E002, a Roblox font) gets a little hexagon in its place
const FACES = { Right: 0, Left: 1, Top: 2, Bottom: 3, Back: 4, Front: 5 };
function letreiro(p, base) {
  const [sx, sy, sz] = p.s;
  const [w, h] = p.face === 'Left' || p.face === 'Right' ? [sz, sy] : p.face === 'Top' || p.face === 'Bottom' ? [sx, sz] : [sx, sy];
  const k = 512 / Math.max(w, h);
  const cv = document.createElement('canvas'); cv.width = Math.max(8, Math.round(w * k)); cv.height = Math.max(8, Math.round(h * k));
  const g = cv.getContext('2d');
  g.fillStyle = 'rgb(' + p.c.join(',') + ')'; g.fillRect(0, 0, cv.width, cv.height);
  let y = 0;
  for (const [texto, cor, frac] of p.linhas) {
    const lh = frac * cv.height;
    let t = texto, icone = false;
    if (t.startsWith('\uE002')) { icone = true; t = t.slice(1).trim(); }
    let fs = lh * 0.8;
    g.font = '900 ' + fs + 'px sans-serif';
    const larg = () => g.measureText(t).width + (icone ? fs * 1.1 : 0);
    while (larg() > cv.width * 0.92 && fs > 4) { fs *= 0.92; g.font = '900 ' + fs + 'px sans-serif'; }
    const x0 = (cv.width - larg()) / 2, ym = y + lh / 2;
    g.fillStyle = 'rgb(' + cor.join(',') + ')'; g.strokeStyle = g.fillStyle; g.textBaseline = 'middle';
    if (icone) {
      const r = fs * 0.4; g.lineWidth = fs * 0.12; g.beginPath();
      for (let i = 0; i < 6; i++) { const a = Math.PI / 6 + i * Math.PI / 3; g.lineTo(x0 + r + r * Math.cos(a), ym + r * Math.sin(a)); }
      g.closePath(); g.stroke();
    }
    g.fillText(t, x0 + (icone ? fs * 1.1 : 0), ym);
    y += lh;
  }
  const tex = new T.CanvasTexture(cv); tex.colorSpace = T.SRGBColorSpace; tex.anisotropy = 8;
  const lista = [base, base, base, base, base, base];
  lista[FACES[p.face] ?? 5] = new T.MeshBasicMaterial({ map: tex });
  return lista;
}
function poe(p) {
  const g = GEO[p.forma] || caixa;
  let material = (p.rf || 0) >= 0.3 && p.t < 0.5 ? brilho(p.c, p.rf) : mat(p.c, p.t, p.neon);
  if (p.linhas && p.face && g === caixa) material = letreiro(p, material);
  const m = new T.Mesh(g, material);
  const f = p.cf;
  const M = new T.Matrix4().set(f[3], f[4], f[5], f[0], f[6], f[7], f[8], f[1], f[9], f[10], f[11], f[2], 0, 0, 0, 1);
  M.multiply(new T.Matrix4().makeScale(p.s[0], p.s[1], p.s[2]));
  m.matrixAutoUpdate = false; m.matrix.copy(M);
  m.castShadow = p.t < 0.5; m.receiveShadow = true;
  s.add(m);
}
for (const p of cena.mapa) poe(p);
for (const p of cena.encontro) poe(p);

const cam = new T.PerspectiveCamera(50, ${W} / ${H}, 1, 3000);
window.foto = (pos, alvo, fov, nevoa) => {
  s.fog.near = nevoa[0]; s.fog.far = nevoa[1]; cam.far = nevoa[1] + 500;
  cam.fov = fov; cam.updateProjectionMatrix();
  cam.position.set(cx + pos[0], cy + pos[1], cz + pos[2]);
  cam.lookAt(cx + alvo[0], cy + alvo[1], cz + alvo[2]);
  r.render(s, cam);
  return true;
};
window.pronto = true;
</script></body></html>`;

(async () => {
  fs.mkdirSync(destino, { recursive: true });
  const br = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const page = await br.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: 2 });
  page.on('pageerror', (e) => console.log('PAGEERR', e.message));
  page.on('console', (c) => { if (c.type() === 'error') console.log('CONSOLE', c.text()); });
  await page.route('http://mapa.local/**', (route) => {
    const p = new URL(route.request().url()).pathname;
    if (p === '/') return route.fulfill({ contentType: 'text/html', body: PAGINA });
    if (p === '/three.module.js') return route.fulfill({ contentType: 'text/javascript', body: fs.readFileSync(THREE) });
    if (p === '/cena.json') return route.fulfill({ contentType: 'application/json', body: fs.readFileSync(cena) });
    return route.fulfill({ status: 404, body: '' });
  });
  await page.goto('http://mapa.local/');
  await page.waitForFunction(() => window.pronto === true, null, { timeout: 180000 });
  // [name, camera offset from the meet centre, look-at offset, field of view]
  const todas = [
    ['visao_geral', [170, 120, 230], [0, 0, 10], 55, [500, 1400]],
    ['chegada', [0, 6, 52], [0, 4, 0], 70, [500, 1400]],
    ['de_cima', [0.01, 520, 0.01], [0, 0, 0], 50, [500, 1400]],
    ['cidade', [260, 380, 420], [-120, 0, -700], 60, [1400, 3200]],
    // the Vitrine VIP (x 41..73, z -38.5..38.5 from the meet centre, the front facing the stage)
    ['vitrine', [6, 11, -36], [58, 5, 4], 62, [500, 1400]],
    ['vitrine_porta', [22, 5.5, -40], [52, 3.5, -22], 62, [500, 1400]],
    ['vitrine_dentro', [43.5, 5.5, -35], [60, 2.5, 2], 72, [500, 1400]],
    ['vitrine_placa', [42.2, 4.4, -12], [47, 3.2, -24], 60, [500, 1400]],
    ['vitrine_cima', [36, 150, 0.01], [36, 0, 0], 55, [500, 1400]],
  ];
  const VISTAS = (process.env.VISTAS || 'visao_geral,chegada,de_cima').split(',');
  const fotos = todas.filter((f) => VISTAS.includes(f[0]));
  for (const [nome, pos, alvo, fov, nevoa] of fotos) {
    await page.evaluate(([a, b, c, d]) => window.foto(a, b, c, d), [pos, alvo, fov, nevoa]);
    await page.screenshot({ path: path.join(destino, nome + '.png') });
    console.log('ok', nome);
  }
  await br.close();
})();
