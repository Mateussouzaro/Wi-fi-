// Renders da fatia vertical (WILD-FATIA; WILD-AMBIENTE; WILD-REGIAO1-FIX: materiais/cores do Ambiente, manhã -> wild-regiao1-*.png): node tests/shoot.js [visao doca barco]   (da pasta do projeto)
// Adaptado do tests/shoot.js do Roube um Carro: Chromium headless + three.js (three.module.js do roblox-idols-neon).
// Terreno = mapa de altura de Shared/Terreno (4 studs) com cor por material; água = planos transparentes nos níveis do
// rio; doca e vegetação = Parts do mock (tests/dump_cena.lua); barco = a malha jon14.glb com as texturas assadas.
// APROXIMAÇÃO da luz Future + Atmosphere do Roblox (sem as texturas de material do Terrain, sem a grama animada, sem
// as ondas/refração da água do Roblox, sem partículas). Grava production/qa/evidence/wild-fatia-<nome>.png.
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), { execSync } = require('child_process');
const raiz = path.join(__dirname, '..');
const three = [path.join(raiz, 'tests/three.module.js'), path.join(raiz, '../roblox-idols-neon/tests/three.module.js')].find(f => fs.existsSync(f));
const saida = path.join(raiz, '../production/qa/evidence');
execSync('python3 -I tests/luau2lua.py src tests/_lua', { cwd: raiz });
const out = execSync('node tests/run_t.js tests/dump_cena.lua', { cwd: raiz, maxBuffer: 1 << 30 }).toString();
const cena = JSON.parse(out.slice(out.indexOf('@@JSON@@') + 8).trim());
// GLB do barco -> malhas (posição, normal, uv, índices) + textura base64 por material; só translações nos nós
function lerGLB(arq) {
  const b = fs.readFileSync(arq); const jl = b.readUInt32LE(12); const j = JSON.parse(b.slice(20, 20 + jl).toString());
  const bin = b.slice(20 + jl + 8);
  const acc = i => { const a = j.accessors[i], bv = j.bufferViews[a.bufferView]; const off = (bv.byteOffset || 0) + (a.byteOffset || 0);
    const n = { SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4 }[a.type] * a.count; const T = { 5126: Float32Array, 5125: Uint32Array, 5123: Uint16Array }[a.componentType];
    return Array.from(new T(bin.buffer.slice(bin.byteOffset + off, bin.byteOffset + off + n * T.BYTES_PER_ELEMENT))); };
  const imgs = (j.images || []).map(im => { const bv = j.bufferViews[im.bufferView]; return 'data:' + im.mimeType + ';base64,' + bin.slice(bv.byteOffset || 0, (bv.byteOffset || 0) + bv.byteLength).toString('base64'); });
  const malhas = [];
  const visitar = (ni, t) => { const n = j.nodes[ni]; const tt = (n.translation || [0, 0, 0]).map((v, k) => v + t[k]);
    if (n.mesh !== undefined) for (const p of j.meshes[n.mesh].primitives) { const mat = j.materials[p.material];
      const tex = mat.pbrMetallicRoughness && mat.pbrMetallicRoughness.baseColorTexture; malhas.push({ nome: n.name, t: tt,
        pos: acc(p.attributes.POSITION), nor: acc(p.attributes.NORMAL), uv: p.attributes.TEXCOORD_0 !== undefined ? acc(p.attributes.TEXCOORD_0) : null,
        idx: acc(p.indices), img: tex ? imgs[j.textures[tex.index].source] : null, metal: (mat.pbrMetallicRoughness.metallicFactor ?? 0), rough: (mat.pbrMetallicRoughness.roughnessFactor ?? 0.6) }); }
    for (const c of n.children || []) visitar(c, tt); };
  for (const r of j.scenes[0].nodes) visitar(r, [0, 0, 0]);
  return malhas;
}
const barco = lerGLB(path.join(raiz, 'assets/exportado/jon14.glb'));
// WILD-REGIAO2: pousada e cabana (GLB sem textura; cor do Lago.AJUSTES.MALHAS) na origem do Modules/Lago
const CASAS = [['lodge', 384, 2.15, 70, 0], ['cabana', 700, 5.7, 62, Math.PI]].map(([n, x, y, z, g]) => ({ malhas: lerGLB(path.join(raiz, `assets/exportado/${n}.glb`)), x, y, z, g }));
const CORC = { Toras: [108, 74, 46], Tabuas: [132, 98, 64], Telhado: [58, 62, 66], Pedra: [118, 114, 106], Janelas: [150, 182, 190], Ferro: [30, 30, 32], Luz: [255, 200, 120], Placa: [92, 62, 40] };
// WILD-AMBIENTE: malhas da vegetação (3 pacotes GLB) + catálogo (centro/tamanho em eixos do Roblox) + atlas tingidos
const VEG = {}; for (const pk of ['veg_arvores', 'veg_rochas', 'veg_margem']) for (const m of lerGLB(path.join(raiz, `assets/exportado/${pk}.glb`))) (VEG[m.nome] = VEG[m.nome] || []).push(m);
const VINFO = JSON.parse(fs.readFileSync(path.join(raiz, 'assets/exportado/vegetacao_info.json')));
const TINTA = {}; for (const e of ['abeto', 'betula', 'amieiro']) TINTA[e] = 'data:image/png;base64,' + fs.readFileSync(path.join(raiz, `assets/exportado/texturas/veg_${e}_b.png`)).toString('base64');
const dk = cena.doca, v1 = cena.vagas[0];
const zRio = x => { const c = cena.centro; for (let i = 0; i < c.length - 1; i++) if (x >= c[i][0] && x <= c[i + 1][0]) { const t = (x - c[i][0]) / 10; return c[i][1] * (1 - t) + c[i + 1][1] * t; } return 0; };
const xb = 70, zb = zRio(xb), yaw = -Math.atan2(zRio(xb + 5) - zRio(xb - 5), 10) - Math.PI / 2; // barco no rio, proa rio abaixo (+X)
const BARCOS = [[v1[0], v1[1], v1[2], 0], [xb, -0.5, zb, yaw]];
const fwB = [-Math.sin(yaw), -Math.cos(yaw)], rtB = [-fwB[1], fwB[0]];
const SHOTS = {
  visao: [[260, 150, 210], [-40, 0, -10], 55],
  doca: [[dk.x - 20, 8, dk.zAgua - 16], [dk.x + 4, 1.5, dk.borda - 4], 60],
  lago: [[455, 70, -175], [660, 0, 30], 60],
  pousada: [[452, 12, 36], [392, 6, 72], 58],
  estreito: [[262, 30, -10], [380, 4, -30], 58],
  barco: [[xb - fwB[0] * 24 + rtB[0] * 9, 8, zb - fwB[1] * 24 + rtB[1] * 9], [xb + fwB[0] * 10, 0.5, zb + fwB[1] * 10], 60],
};
const html = `<!doctype html><html><body style="margin:0;background:#000">
<script type="importmap">{ "imports": { "three": "./three.module.js" } }</script>
<script type="module">
import * as THREE from "three";
const C = await (await fetch("cena.json")).json(); const BARCO = await (await fetch("barco.json")).json(); const VEGD = await (await fetch("veg.json")).json(); const BARCOS = ${JSON.stringify(BARCOS)}; const CASAS = ${JSON.stringify(CASAS)}; const CORC = ${JSON.stringify(CORC)};
const W = 1280, H = 720;
const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
r.setSize(W, H); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFSoftShadowMap;
r.toneMapping = THREE.ACESFilmicToneMapping; r.toneMappingExposure = 1.05; r.outputColorSpace = THREE.SRGBColorSpace;
document.body.appendChild(r.domElement);
const sc = new THREE.Scene();
// céu de manhã clara (Atmosphere azul 196,211,222) e sol alto-leste (ClockTime 10,2)
const ceuG = new THREE.SphereGeometry(3000, 48, 24); const cor = []; const pp = ceuG.attributes.position;
const alto = new THREE.Color(0.30, 0.52, 0.82), hor = new THREE.Color(0.80, 0.86, 0.90);
for (let i = 0; i < pp.count; i++) { const t = Math.max(0, pp.getY(i) / 3000); const k = hor.clone().lerp(alto, Math.pow(t, 0.45));  cor.push(k.r, k.g, k.b); }
ceuG.setAttribute("color", new THREE.Float32BufferAttribute(cor, 3));
const ceu = new THREE.Mesh(ceuG, new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.BackSide, fog: false })); sc.add(ceu);
const env = new THREE.Scene(); env.add(ceu.clone()); const pm = new THREE.PMREMGenerator(r); sc.environment = pm.fromScene(env, 0.03).texture;
sc.fog = new THREE.Fog(0xc4d3de, 300, 1300);
sc.add(new THREE.HemisphereLight(0xc8d4e8, 0x6a5a44, 0.75));
const sol = new THREE.DirectionalLight(0xfff1dc, 2.5); sol.position.set(320, 420, 160); sol.target.position.set(0, 0, 0); sol.castShadow = true;
sol.shadow.mapSize.set(4096, 4096); sol.shadow.bias = -0.0005; sol.shadow.normalBias = 0.4;
sol.target.position.set(300, 0, 0); sol.position.set(620, 420, 160); Object.assign(sol.shadow.camera, { left: -800, right: 800, top: 420, bottom: -420, near: 1, far: 1600 }); sc.add(sol, sol.target);
// terreno
const T = C.terreno; const MCOR = C.cores;
const g = new THREE.PlaneGeometry((T.nx - 1) * T.passo, (T.nz - 1) * T.passo, T.nx - 1, T.nz - 1); g.rotateX(-Math.PI / 2);
const P = g.attributes.position; const vc = [];
for (let i = 0; i < P.count; i++) { const ix = i % T.nx, iz = Math.floor(i / T.nx); const k = ix * T.nz + iz;
  P.setXYZ(i, T.x0 + ix * T.passo, T.h[k], T.z0 + iz * T.passo);
  const c = MCOR[T.m[k]] || MCOR[4]; const n = 0.88 + 0.24 * (Math.sin(ix * 12.9898 + iz * 78.233) * 43758.5453 % 1 + 1) % 1; vc.push(c[0] * n, c[1] * n, c[2] * n); }
g.setAttribute("color", new THREE.Float32BufferAttribute(vc, 3)); g.computeVertexNormals();
const terr = new THREE.Mesh(g, new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.95 })); terr.receiveShadow = true; terr.castShadow = true; sc.add(terr);
// água (Terrain WaterColor 20,72,60; transparência 0,62; reflexo 0,3)
const agua = new THREE.MeshPhysicalMaterial({ color: 0x14483c, roughness: 0.08, metalness: 0.0, transmission: 0, transparent: true, opacity: 0.7, envMapIntensity: 0.7, clearcoat: 1, clearcoatRoughness: 0.08 });
const pA = new THREE.Mesh(new THREE.PlaneGeometry(1500, 680), agua); pA.rotation.x = -Math.PI / 2; pA.position.set(315, 0, 0); pA.receiveShadow = true; sc.add(pA);
const pB = new THREE.Mesh(new THREE.PlaneGeometry(165, 680), agua); pB.rotation.x = -Math.PI / 2; pB.position.set(-420 + 82.5 - 3, 16, 0); sc.add(pB);
// cascata: faixa branca inclinada + névoa
const cx = C.cachoeira; const zc = C.centro.find(c => c[0] >= cx)[1];
const queda = new THREE.Mesh(new THREE.PlaneGeometry(19, 38), new THREE.MeshStandardMaterial({ color: 0xe8f2f0, transparent: true, opacity: 0.85, roughness: 0.3, side: THREE.DoubleSide }));
queda.position.set(cx, 8, zc); queda.rotation.set(-Math.PI / 2, Math.atan2(16, 10), Math.PI / 2, "YXZ"); queda.rotation.order = "YXZ"; queda.lookAt(cx + 10, 0, zc); queda.rotateX(Math.PI / 2); sc.add(queda);
for (let i = 0; i < 14; i++) { const s = new THREE.Mesh(new THREE.SphereGeometry(3 + (i % 4), 10, 8), new THREE.MeshBasicMaterial({ color: 0xf4f6f4, transparent: true, opacity: 0.22 }));
  s.position.set(cx + 6 + (i % 5) * 2.2, 1 + (i % 3), zc - 12 + i * 1.8); sc.add(s); }
// partes (doca, vegetação)
for (const p of C.partes) { let geo; const [sx, sy, sz] = p.s;
  if (p.sh === "PartType.Cylinder") { geo = new THREE.CylinderGeometry(Math.min(sy, sz) / 2, Math.min(sy, sz) / 2, sx, 14); geo.rotateZ(Math.PI / 2); }
  else if (p.sh === "PartType.Ball") { const k = Math.min(sx, sy, sz); geo = new THREE.IcosahedronGeometry(k / 2, 2); }
  else geo = new THREE.BoxGeometry(sx, sy, sz);
  const m = p.m.replace("Material.", ""); const neon = m === "Neon";
  const mat = new THREE.MeshStandardMaterial({ color: new THREE.Color(...p.col), roughness: m === "Metal" ? 0.4 : 0.9, metalness: m === "Metal" ? 0.5 : 0,
    emissive: neon ? new THREE.Color(...p.col) : 0x000000, emissiveIntensity: neon ? 1.3 : 0, flatShading: m === "LeafyGrass" || m === "Slate" });
  const me = new THREE.Mesh(geo, mat); const R = p.r;
  me.applyMatrix4(new THREE.Matrix4().set(R[0], R[1], R[2], p.p[0], R[3], R[4], R[5], p.p[1], R[6], R[7], R[8], p.p[2], 0, 0, 0, 1));
  me.castShadow = true; me.receiveShadow = true; sc.add(me); }
const lamp = C.partes.find(p => p.n === "Lampiao"); if (lamp) { const l = new THREE.PointLight(0xffc482, 30, 16, 2); l.position.set(...lamp.p); sc.add(l); }
for (const c of CASAS) { const gC = new THREE.Group(); for (const m of c.malhas) { const geo = new THREE.BufferGeometry(); geo.setAttribute("position", new THREE.Float32BufferAttribute(m.pos, 3));
  geo.setAttribute("normal", new THREE.Float32BufferAttribute(m.nor, 3)); geo.setIndex(m.idx); const k = CORC[m.nome] || [200, 200, 200];
  const mat = new THREE.MeshStandardMaterial({ color: new THREE.Color(k[0] / 255, k[1] / 255, k[2] / 255).convertSRGBToLinear(), roughness: 0.85, emissive: m.nome === "Luz" ? 0xffc070 : 0x000000 });
  const me = new THREE.Mesh(geo, mat); me.position.set(...m.t); me.castShadow = true; me.receiveShadow = true; gC.add(me); }
  gC.position.set(c.x, c.y, c.z); gC.rotation.y = c.g; sc.add(gC); }
// barcos (malha jon14 com as texturas assadas)
const espera = [];
const grupoBarco = () => { const gB = new THREE.Group();
  for (const m of BARCO) { const geo = new THREE.BufferGeometry(); geo.setAttribute("position", new THREE.Float32BufferAttribute(m.pos, 3));
    geo.setAttribute("normal", new THREE.Float32BufferAttribute(m.nor, 3)); if (m.uv) geo.setAttribute("uv", new THREE.Float32BufferAttribute(m.uv, 2)); geo.setIndex(m.idx);
    const mat = new THREE.MeshStandardMaterial({ color: 0xffffff, metalness: Math.min(m.metal, 0.6), roughness: Math.max(m.rough, 0.3) });
    if (m.img) { const tl = new THREE.TextureLoader(); espera.push(new Promise(res => tl.load(m.img, t => { t.flipY = false; t.colorSpace = THREE.SRGBColorSpace; mat.map = t; mat.needsUpdate = true; res(); }, undefined, res))); }
    const me = new THREE.Mesh(geo, mat); me.position.set(...m.t); me.castShadow = true; me.receiveShadow = true; gB.add(me); }
  return gB; };
for (const [x, y, z, yw] of BARCOS) { const b = grupoBarco(); b.position.set(x, y, z); b.rotation.y = yw; sc.add(b);
  if (yw !== 0) for (let i = 0; i < 26; i++) { const d = 8 + i * 1.6; const w = 0.8 + i * 0.32; const fw = new THREE.Vector3(-Math.sin(yw), 0, -Math.cos(yw)); const rt = new THREE.Vector3(-fw.z, 0, fw.x);
    for (const s of [-1, 1]) { const f = new THREE.Mesh(new THREE.CircleGeometry(0.9 + i * 0.12, 10), new THREE.MeshBasicMaterial({ color: 0xf0f6f4, transparent: true, opacity: 0.55 * (1 - i / 26) }));
      f.rotation.x = -Math.PI / 2; const p = new THREE.Vector3(x, 0.06, z).addScaledVector(fw, -d).addScaledVector(rt, s * w * 0.9); f.position.copy(p); sc.add(f); } } }
// vegetação em malha: um InstancedMesh por (malha, primitiva, tinta); matriz = T(p) * R * S(s) * T(-centro)
const grupos = {};
for (const o of C.malhas) { const k = o.n + (o.alt ? "_b" : ""); (grupos[k] = grupos[k] || []).push(o); }
for (const [k, lista] of Object.entries(grupos)) { const nome = k.replace(/_b$/, ""); const info = VEGD.info[nome]; const prims = VEGD.malhas[nome]; if (!prims) continue;
  const alt = k.endsWith("_b") && info.especie ? VEGD.tinta[info.especie] : null;
  for (const m of prims) { const geo = new THREE.BufferGeometry(); geo.setAttribute("position", new THREE.Float32BufferAttribute(m.pos, 3));
    geo.setAttribute("normal", new THREE.Float32BufferAttribute(m.nor, 3)); if (m.uv) geo.setAttribute("uv", new THREE.Float32BufferAttribute(m.uv, 2)); geo.setIndex(m.idx);
    const mat = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.92, metalness: 0 });
    const src = alt || m.img; if (src) { const tl = new THREE.TextureLoader(); espera.push(new Promise(res => tl.load(src, t => { t.flipY = false; t.colorSpace = THREE.SRGBColorSpace; mat.map = t; mat.needsUpdate = true; res(); }, undefined, res))); }
    const im = new THREE.InstancedMesh(geo, mat, lista.length); im.castShadow = info.tipo !== "grama" && info.tipo !== "ninfeia"; im.receiveShadow = true;
    lista.forEach((o, i) => { const R = o.r; const sx = o.s[0] / info.tamanho[0], sy = o.s[1] / info.tamanho[1], sz = o.s[2] / info.tamanho[2];
      const M = new THREE.Matrix4().set(R[0], R[1], R[2], o.p[0], R[3], R[4], R[5], o.p[1], R[6], R[7], R[8], o.p[2], 0, 0, 0, 1)
        .multiply(new THREE.Matrix4().makeScale(sx, sy, sz)).multiply(new THREE.Matrix4().makeTranslation(-info.centro[0], -info.centro[1], -info.centro[2]));
      im.setMatrixAt(i, M); });
    sc.add(im); } }
await Promise.all(espera);
const cam = new THREE.PerspectiveCamera(60, W / H, 0.3, 4000);
window.shot = (pos, look, fov) => { cam.fov = fov; cam.updateProjectionMatrix(); cam.position.set(...pos); cam.lookAt(...look); r.render(sc, cam); return true; };
window.ready = true;
</script></body></html>`;
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage({ viewport: { width: 1280, height: 720 } });
  p.on('console', m => { if (m.type() === 'error') console.log('console', m.text()); });
  p.on('pageerror', e => console.log('pageerror', e.message));
  await p.route('http://local.test/**', async rq => {
    const n = path.basename(new URL(rq.request().url()).pathname);
    if (n === 'cena.json') return rq.fulfill({ body: JSON.stringify(cena), contentType: 'application/json' });
    if (n === 'barco.json') return rq.fulfill({ body: JSON.stringify(barco), contentType: 'application/json' });
    if (n === 'veg.json') return rq.fulfill({ body: JSON.stringify({ malhas: VEG, info: VINFO, tinta: TINTA }), contentType: 'application/json' });
    if (n === 'three.module.js') return rq.fulfill({ body: fs.readFileSync(three), contentType: 'text/javascript' });
    return rq.fulfill({ body: html, contentType: 'text/html' });
  });
  await p.goto('http://local.test/index.html');
  await p.waitForFunction('window.ready===true', null, { timeout: 300000 });
  fs.mkdirSync(saida, { recursive: true });
  const nomes = process.argv.slice(2).length ? process.argv.slice(2) : Object.keys(SHOTS);
  for (const n of nomes) { await p.evaluate(([a, c, f]) => window.shot(a, c, f), SHOTS[n]);
    const f = path.join(saida, ['lago', 'pousada', 'estreito'].includes(n) ? `wild-regiao2-${n}.png` : `wild-regiao1-${n}.png`); await p.screenshot({ path: f }); console.log(f); }
  await b.close();
})();
