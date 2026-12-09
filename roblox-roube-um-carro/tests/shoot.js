// Renders do mapa v3 (ROUBE-V3-MAPA; antes G1a): node tests/shoot.js [nome ...]   (da pasta do projeto)
// Monta o mapa no mock (tests/dump_mapa.lua), desenha com three.js (Chromium headless + three.module.js do
// roblox-idols-neon) e grava production/qa/evidence/roube-mapa-<nome>.png. Aproximação da luz Future do Roblox.
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), os = require('os'), { execSync } = require('child_process');
const raiz = path.join(__dirname, '..');
const three = [path.join(raiz, 'tests/three.module.js'), path.join(raiz, '../roblox-idols-neon/tests/three.module.js'), path.join(raiz, '../roblox-fazenda-amiga/tests/three.module.js')].find(f => fs.existsSync(f));
const saida = path.join(raiz, '../production/qa/evidence');
// [câmera, alvo, fov, névoa? [cor, perto, longe]] (ROUBE-V3-MAPA: névoa por bioma, como o Shared/Clima no cliente)
const SHOTS = {
  visao: [[0, 95, -70], [0, 0, 200], 60, [0xc8e6ff, 300, 1300]],
  grama: [[0, 12, -14], [0, 9, 60], 66, [0xd6f2c8, 260, 1300]],
  neve: [[0, 14, 150], [0, 9, 230], 66, [0xe2f0ff, 220, 1100]],
  doces: [[0, 14, 270], [0, 9, 350], 66, [0xffd8ec, 220, 1100]],
  lava: [[0, 14, 190], [0, 9, 270], 66, [0xff9670, 200, 1000]],
  espaco: [[0, 14, 345], [0, 16, 430], 66, [0x786ec8, 240, 1200]],
  cobertura: [[8, 7, 108], [-15, 3, 160], 62, [0xbee2be, 260, 1300]],
  torre: [[26, 30, 368], [0, 30, 410], 64, [0x786ec8, 300, 1400]],
};
execSync('python3 -I tests/luau2lua.py src tests/_lua', { cwd: raiz });
const out = execSync('node tests/run_t.js tests/dump_mapa.lua', { cwd: raiz, maxBuffer: 1 << 30 }).toString();
const json = out.slice(out.indexOf('@@JSON@@') + 8).trim();
const parts = JSON.parse(json);
console.log('pecas desenhadas:', parts.length);
const html = `<!doctype html><html><body style="margin:0;background:#000">
<script type="importmap">{ "imports": { "three": "./three.module.js" } }</script>
<script type="module">
import * as THREE from "three";
const parts = await (await fetch("parts.json")).json();
const W = 1280, H = 720;
const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
r.setSize(W, H); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFSoftShadowMap;
r.toneMapping = THREE.AgXToneMapping ? THREE.AgXToneMapping : THREE.ACESFilmicToneMapping; r.toneMappingExposure = 1.25; r.outputColorSpace = THREE.SRGBColorSpace;
document.body.appendChild(r.domElement);
const sc = new THREE.Scene();
// céu: gradiente azul (art-direction: 110,190,255 -> horizonte 190,230,255), também usado como reflexo (PMREM)
function ceu() { const g = new THREE.SphereGeometry(2500, 32, 16); const cor = []; const p = g.attributes.position;
  const a = new THREE.Color(110/255, 190/255, 255/255), b = new THREE.Color(200/255, 235/255, 255/255);
  for (let i = 0; i < p.count; i++) { const t = Math.max(0, p.getY(i) / 2500); const c = b.clone().lerp(a, Math.pow(t, 0.55)); if (p.getY(i) < 0) c.set(0x9aa6b8); cor.push(c.r, c.g, c.b); }
  g.setAttribute("color", new THREE.Float32BufferAttribute(cor, 3));
  return new THREE.Mesh(g, new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.BackSide })); }
const env = new THREE.Scene(); env.add(ceu()); const sol = new THREE.Mesh(new THREE.SphereGeometry(120), new THREE.MeshBasicMaterial({ color: 0xffffff })); sol.position.set(-900, 1400, -1100); env.add(sol);
sc.environment = new THREE.PMREMGenerator(r).fromScene(env, 0.02).texture;
sc.add(ceu());
sc.fog = new THREE.Fog(0xc8e6ff, 500, 1500);
sc.add(new THREE.HemisphereLight(0xdff0ff, 0x7a8a60, 0.9));
const sun = new THREE.DirectionalLight(0xfff4e0, 2.4); sun.position.set(-160, 260, -220); sun.castShadow = true;
sun.shadow.mapSize.set(8192, 8192); sun.shadow.bias = -0.0004; sun.shadow.normalBias = 0.3;
Object.assign(sun.shadow.camera, { left: -420, right: 420, top: 420, bottom: -420, near: 1, far: 1200 }); sun.target.position.set(0, 0, 100); sun.position.set(-160, 300, -120);
sc.add(sun); sc.add(sun.target);
const imagens = {}, espera = [];
const FACES = ["Right", "Left", "Top", "Bottom", "Back", "Front"];
const css = c => \`rgb(\${c.map(v => Math.round(v * 255)).join(",")})\`;
function dimsFace(f, sx, sy, sz) { return f === "Right" || f === "Left" ? [sz, sy] : f === "Top" || f === "Bottom" ? [sx, sz] : [sx, sy]; }
function texturaTexto(p, w, h) {
  const k = Math.min(24, 2048 / Math.max(w, h)); const cv = document.createElement("canvas");
  cv.width = Math.max(8, Math.round(w * k)); cv.height = Math.max(8, Math.round(h * k));
  const c = cv.getContext("2d"); c.fillStyle = css(p.col); c.fillRect(0, 0, cv.width, cv.height);
  const linhas = (p.txts || p.txt || "").split("|").filter(x => x);
  const W = cv.width, H = cv.height;
  const escrever = (t, x, y, ww, hh, cor) => { let fs = hh * 0.9; c.font = \`900 \${fs}px Arial Black, Arial\`;
    while (c.measureText(t).width > ww && fs > 6) { fs *= 0.92; c.font = \`900 \${fs}px Arial Black, Arial\`; }
    c.fillStyle = cor; c.textAlign = "center"; c.textBaseline = "middle"; c.lineWidth = fs * 0.12; c.strokeStyle = "rgba(0,0,0,0.6)";
    c.strokeText(t, x, y); c.fillText(t, x, y); };
  linhas.forEach((t, i) => escrever(t, W / 2, H * (i + 0.5) / linhas.length, W * 0.9, H * 0.8 / linhas.length, css(p.tc || [1, 1, 1])));
  const tex = new THREE.CanvasTexture(cv); tex.colorSpace = THREE.SRGBColorSpace; return tex;
}
for (const p of parts) {
  let g; const [sx, sy, sz] = p.s;
  if (p.sh === "PartType.Cylinder") { g = new THREE.CylinderGeometry(Math.min(sy, sz) / 2, Math.min(sy, sz) / 2, sx, 28); g.rotateZ(Math.PI / 2); }
  else if (p.sh === "PartType.Ball") { const k = Math.min(sx, sy, sz); g = new THREE.SphereGeometry(k / 2, 18, 12); g.scale(sx / k, sy / k, sz / k); }
  else if (p.c === "WedgePart") {
    const sh = new THREE.Shape(); sh.moveTo(-sz / 2, -sy / 2); sh.lineTo(sz / 2, -sy / 2); sh.lineTo(sz / 2, sy / 2); sh.closePath();
    g = new THREE.ExtrudeGeometry(sh, { depth: sx, bevelEnabled: false });
    g.applyMatrix4(new THREE.Matrix4().set(0, 0, 1, -sx / 2, 0, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1));
  } else g = new THREE.BoxGeometry(sx, sy, sz);
  const col = new THREE.Color(...p.col); const m = p.m.replace("Material.", "");
  const neon = m === "Neon", glass = m === "Glass", ff = m === "ForceField", metal = m === "Metal" || m === "DiamondPlate" || m === "CorrugatedSteel";
  const rough = glass ? 0.06 : metal ? 0.35 : m === "Concrete" || m === "Slate" ? 0.8 : m === "Wood" ? 0.7 : Math.max(0.08, 0.42 - p.rf * 3);
  const op = ff ? 0.35 : glass && p.t > 0 ? Math.max(0.35, 1 - p.t) : 1 - p.t;
  const mat = new THREE.MeshStandardMaterial({ side: p.c === "WedgePart" ? THREE.DoubleSide : THREE.FrontSide,
    color: col, roughness: rough, metalness: metal ? 0.55 : glass ? 0.25 : 0, envMapIntensity: glass ? 1.6 : 0.9,
    emissive: neon || ff ? col : 0x000000, emissiveIntensity: neon ? 1.15 : ff ? 0.6 : 0, transparent: op < 1, opacity: op, depthWrite: op >= 1 });
  let mats = mat;
  if (p.fc && g.type === "BoxGeometry") mats = FACES.map(f => p.fc === f ? (t => new THREE.MeshStandardMaterial({ map: t, roughness: 0.5, emissive: 0xffffff, emissiveMap: t, emissiveIntensity: 0.45 }))(texturaTexto(p, ...dimsFace(f, sx, sy, sz))) : mat);
  const me = new THREE.Mesh(g, mats); const R = p.r;
  me.applyMatrix4(new THREE.Matrix4().set(R[0], R[1], R[2], p.p[0], R[3], R[4], R[5], p.p[1], R[6], R[7], R[8], p.p[2], 0, 0, 0, 1));
  me.castShadow = !neon && op >= 1 && !(p.nc && Math.max(sx, sy, sz) < 1); me.receiveShadow = true; sc.add(me);
}
const cam = new THREE.PerspectiveCamera(60, W / H, 0.5, 4000);
window.shot = (pos, look, fov, nv) => { const n = nv || [0xc8e6ff, 500, 1500]; sc.fog.color.setHex(n[0]); sc.fog.near = n[1]; sc.fog.far = n[2]; cam.fov = fov || 60; cam.updateProjectionMatrix(); cam.position.set(...pos); cam.lookAt(...look); r.render(sc, cam); return true; };
await Promise.all(espera);
window.ready = true;
</script></body></html>`;
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage({ viewport: { width: 1280, height: 720 } });
  p.on('console', m => { if (m.type() === 'error') console.log('console', m.text()); });
  p.on('pageerror', e => console.log('pageerror', e.message));
  await p.route('http://local.test/**', async rq => {
    const n = path.basename(new URL(rq.request().url()).pathname);
    if (n === 'parts.json') return rq.fulfill({ body: json, contentType: 'application/json' });
    if (n === 'three.module.js') return rq.fulfill({ body: fs.readFileSync(three), contentType: 'text/javascript' });
    return rq.fulfill({ body: html, contentType: 'text/html' });
  });
  await p.goto('http://local.test/index.html');
  await p.waitForFunction('window.ready===true', null, { timeout: 300000 });
  fs.mkdirSync(saida, { recursive: true });
  const nomes = process.argv.slice(2).length ? process.argv.slice(2) : Object.keys(SHOTS);
  for (const n of nomes) {
    await p.evaluate(([a, c, f, nv]) => window.shot(a, c, f, nv), SHOTS[n]);
    const f = path.join(saida, `roube-v3-mapa-${n}.png`);
    await p.screenshot({ path: f }); console.log(f);
  }
  await b.close();
})();
