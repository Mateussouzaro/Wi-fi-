// Draws the drift and turbo effects recorded by tests/dump_efeitos.lua (the real EfeitosCarro client run in the mock)
// into PNGs, on the map scene of tests/cena_mapa.py, with three.js: porto-efeitos-<scene>.png for the scenes deriva,
// turbo, estouro and lado.
// What is real: the emitter settings, when and how much each emitter emitted and where its attachment was at every
// update (so the smoke follows the path the car drove), the Emit() bursts, the skid mark parts and their fade, the
// textures (efeito_*.png from tools/arte_efeitos.py). What is approximated: the particles are re-simulated here the way
// a ParticleEmitter is documented to behave (spread cone, speed and lifetime ranges, drag halving the speed, acceleration,
// velocity inheritance, LockedToPart, size/transparency/colour over the lifetime, additive light emission, rotation,
// VelocityParallel) with a seeded random generator, not by Roblox; particles are unlit billboards; the cars are boxes
// and cylinders of their parts' real size (meshes as their bounding box); the exhaust PointLight is not drawn.
// In the "lado" scene the three cars are held in place while their seats report 93 % of their top speed, so particles
// that are not locked to the car are shifted back by the distance the car would have covered (as seen from the car).
//   [THREE=three.module.js] node tests/render_efeitos.js <scene.json> <efeitos.txt> <textures folder> <output folder>
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const [cena, efeitos, texturas, destino] = process.argv.slice(2);
if (!destino) {
  console.error('usage: node tests/render_efeitos.js <scene.json> <efeitos.txt> <textures folder> <output folder>');
  process.exit(2);
}
const THREE = process.env.THREE || path.resolve(__dirname, '../../roblox-fazenda-amiga/tests/three.module.js');
const W = 800, H = 450;
// the dump prints one line "CENAS <json>" (anything else on stdout is ignored)
const linha = fs.readFileSync(efeitos, 'utf8').split('\n').find((l) => l.startsWith('CENAS '));
if (!linha) { console.error('no "CENAS " line in ' + efeitos); process.exit(1); }
const DADOS = linha.slice(6);

const PAGINA = `<!doctype html><html><head><meta charset="utf-8"><style>html,body{margin:0;background:#9cc4e8}canvas{display:block}</style></head>
<body><script type="module">
import * as T from '/three.module.js';
const mapa = await (await fetch('/cena.json')).json();
const dados = await (await fetch('/efeitos.json')).json();
const [cx, cy, cz] = mapa.centro;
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
s.add(sol, sol.target);
sol.castShadow = true; sol.shadow.mapSize.set(2048, 2048); sol.shadow.bias = -0.0004;
const chao = new T.Mesh(new T.PlaneGeometry(6000, 6000), new T.MeshLambertMaterial({ color: 0x7d8a6a }));
chao.rotation.x = -Math.PI / 2; chao.position.set(0, -6, 0); chao.receiveShadow = true; s.add(chao);

// ---------------------------------------------------------------- parts (as in render_mapa.js)
const caixa = new T.BoxGeometry(1, 1, 1);
const cilindro = new T.CylinderGeometry(0.5, 0.5, 1, 28); cilindro.rotateZ(Math.PI / 2); // Roblox cylinders lie on X
const bola = new T.SphereGeometry(0.5, 20, 14);
const cunha = (() => {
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
    mats.set(k, new T.MeshLambertMaterial({ color: cor, transparent: t > 0.01, opacity: 1 - t, emissive: neon ? cor : 0x000000 }));
  }
  return mats.get(k);
}
// a CFrame's 12 components (x y z r00 r01 r02 r10 r11 r12 r20 r21 r22), relative to the map centre
function matriz(f) {
  return new T.Matrix4().set(f[3], f[4], f[5], f[0] - cx, f[6], f[7], f[8], f[1] - cy, f[9], f[10], f[11], f[2] - cz, 0, 0, 0, 1);
}
function poe(p, grupo) {
  const m = new T.Mesh(GEO[p.forma] || caixa, mat(p.c, p.t, p.neon));
  m.matrixAutoUpdate = false;
  m.matrix.copy(matriz(p.cf).multiply(new T.Matrix4().makeScale(p.s[0], p.s[1], p.s[2])));
  m.castShadow = p.t < 0.5; m.receiveShadow = true;
  grupo.add(m);
}
for (const p of mapa.mapa) poe(p, s);
for (const p of mapa.encontro) poe(p, s);

// ---------------------------------------------------------------- textures
const carregador = new T.TextureLoader();
const TEX = {};
for (const n of ['fumaca', 'chama', 'faisca', 'clarao', 'marca']) {
  TEX[n] = await carregador.loadAsync('/tex/efeito_' + n + '.png');
  TEX[n].colorSpace = T.SRGBColorSpace;
}

// ---------------------------------------------------------------- particles
// seeded generator (mulberry32): the same picture every run
function gerador(semente) {
  let a = semente >>> 0;
  return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
const ordena = (seq) => seq.slice().sort((a, b) => a[0] - b[0]);
function avalia(seq, x) { // NumberSequence / ColorSequence, linear between keypoints
  if (x <= seq[0][0]) return seq[0][1];
  for (let i = 1; i < seq.length; i++) {
    if (x <= seq[i][0]) {
      const [t0, a] = seq[i - 1], [t1, b] = seq[i];
      const f = t1 > t0 ? (x - t0) / (t1 - t0) : 0;
      return Array.isArray(a) ? a.map((v, k) => v + (b[k] - v) * f) : a + (b - a) * f;
    }
  }
  return seq[seq.length - 1][1];
}
const DIRECAO = { Right: [1, 0, 0], Left: [-1, 0, 0], Top: [0, 1, 0], Bottom: [0, -1, 0], Back: [0, 0, 1], Front: [0, 0, -1] };
const faixa = (rng, [a, b]) => a + (b - a) * rng();
// a direction inside the emitter's SpreadAngle (degrees around two axes perpendicular to the emission direction)
function espalhar(rng, d, sx, sy) {
  const u = new T.Vector3(0, 1, 0);
  if (Math.abs(d.dot(u)) > 0.9) u.set(1, 0, 0);
  const w = new T.Vector3().crossVectors(d, u).normalize();
  u.crossVectors(w, d).normalize();
  const q1 = new T.Quaternion().setFromAxisAngle(u, T.MathUtils.degToRad((rng() * 2 - 1) * sx));
  const q2 = new T.Quaternion().setFromAxisAngle(w, T.MathUtils.degToRad((rng() * 2 - 1) * sy));
  return d.clone().applyQuaternion(q1).applyQuaternion(q2).normalize();
}
// every particle alive at the moment of the picture, simulated from the recorded samples
function particulas(cenaE, parado) {
  const T0 = cenaE.t;
  const vivas = [];
  for (const e of cenaE.emissores) {
    const a = e.aj, rng = gerador(e.id * 7919 + 17);
    const am = e.amostras;
    if (!am.length) continue;
    const fim = am[am.length - 1];
    const AT = matriz(fim.cf); // the attachment at the moment of the picture
    const dirLocal = new T.Vector3(...DIRECAO[a.dir]);
    const nascer = (tNasce, cfA, cfB, f, v) => {
      const vida = faixa(rng, a.vida);
      const idade = T0 - tNasce;
      const veloc = faixa(rng, a.vel);
      const d = espalhar(rng, dirLocal, a.espalha[0], a.espalha[1]);
      const giro = faixa(rng, a.giro), giroVel = faixa(rng, a.giroVel);
      if (idade < 0 || idade >= vida) return;
      let pos, vel;
      if (a.preso) { // LockedToPart: moves with the attachment, in its frame
        const local = d.clone().multiplyScalar(veloc * idade);
        pos = local.applyMatrix4(AT);
        vel = d.clone().transformDirection(AT).multiplyScalar(veloc);
      } else {
        const MA = matriz(cfA), MB = matriz(cfB);
        const pa = new T.Vector3().setFromMatrixPosition(MA), pb = new T.Vector3().setFromMatrixPosition(MB);
        pos = pa.lerp(pb, f);
        const herdada = new T.Vector3(...v).multiplyScalar(a.herda);
        vel = d.clone().transformDirection(MB).multiplyScalar(veloc).add(herdada);
        const acel = new T.Vector3(...a.acel);
        const h = 1 / 240;
        for (let t = 0; t < idade; t += h) { // drag halves the speed every 1/Drag seconds
          const dt = Math.min(h, idade - t);
          vel.addScaledVector(acel, dt).multiplyScalar(Math.pow(2, -a.arrasto * dt));
          pos.addScaledVector(vel, dt);
        }
        if (parado) pos.addScaledVector(new T.Vector3(...v), -idade); // seen from a car that is really moving
      }
      vivas.push({ e, pos, vel, x: idade / vida, tam: fim.tam, giro: giro + giroVel * idade });
    };
    // continuous emission: the state set at an update holds until the next one
    let acc = 0;
    for (let k = 0; k < am.length; k++) {
      const b = am[k], a0 = am[Math.max(0, k - 1)];
      const dt = b.t - (k > 0 ? a0.t : 0);
      if (!b.on || b.taxa <= 0 || dt <= 0) { acc = 0; continue; }
      acc += b.taxa * dt;
      while (acc >= 1) {
        acc -= 1;
        const f = rng();
        nascer(b.t - dt * (1 - f), a0.cf, b.cf, f, b.v);
      }
    }
    // Emit() bursts come out at the update after the one that recorded them
    for (const raj of cenaE.rajadas.filter((x) => x.id === e.id)) {
      const b = am.find((x) => x.t > raj.t + 1e-6) || fim;
      for (let i = 0; i < raj.n; i++) nascer(b.t, b.cf, b.cf, 1, b.v);
    }
  }
  return vivas;
}

const cam = new T.PerspectiveCamera(50, ${W} / ${H}, 0.3, 3000);
function sprites(vivas, grupo) {
  cam.updateMatrixWorld();
  const tela = (p) => p.clone().project(cam);
  for (const p of vivas) {
    const a = p.e.aj;
    const transp = avalia(ordena(a.transp), p.x);
    const tam = avalia(ordena(p.tam), p.x);
    const cor = avalia(ordena(a.cor), p.x);
    if (transp >= 0.995 || tam <= 0.001) continue;
    let rot = T.MathUtils.degToRad(p.giro);
    if (a.paralelo && p.vel.lengthSq() > 1e-6) { // VelocityParallel: the texture's top along the velocity on screen
      const p0 = tela(p.pos), p1 = tela(p.pos.clone().addScaledVector(p.vel.clone().normalize(), 0.05));
      rot = Math.atan2(p1.y - p0.y, (p1.x - p0.x) * (${W} / ${H})) - Math.PI / 2;
    }
    const aditivo = a.le >= 0.5;
    const m = new T.SpriteMaterial({
      map: TEX[a.tex], color: new T.Color().setRGB(cor[0], cor[1], cor[2], T.SRGBColorSpace), rotation: rot,
      transparent: true, opacity: 1 - transp, depthWrite: false, fog: true,
      blending: aditivo ? T.AdditiveBlending : T.NormalBlending,
    });
    const sp = new T.Sprite(m);
    sp.position.copy(p.pos); sp.scale.set(tam, tam, 1);
    grupo.add(sp);
  }
}
// skid marks: the Decal on the part's top face, or the dark part itself when the texture failed
const plano = new T.PlaneGeometry(1, 1); plano.rotateX(-Math.PI / 2); // image top toward the part's front (-Z)
function marcas(lista, grupo) {
  for (const k of lista) {
    const m = new T.Mesh(plano, new T.MeshLambertMaterial({
      map: k.tex ? TEX.marca : null, color: k.tex ? 0xffffff : 0x1c1c1e, transparent: true, opacity: 1 - k.tr,
      depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2,
    }));
    m.matrixAutoUpdate = false;
    m.matrix.copy(matriz(k.cf).multiply(new T.Matrix4().makeTranslation(0, k.s[1] / 2 + 0.004, 0))
      .multiply(new T.Matrix4().makeScale(k.s[0], 1, k.s[2])));
    m.receiveShadow = true;
    grupo.add(m);
  }
}

window.foto = (nome) => {
  const c = dados.cenas[nome];
  const grupo = new T.Group(); s.add(grupo);
  const pos = new T.Vector3(c.camera.pos[0] - cx, c.camera.pos[1] - cy, c.camera.pos[2] - cz);
  const alvo = new T.Vector3(c.camera.alvo[0] - cx, c.camera.alvo[1] - cy, c.camera.alvo[2] - cz);
  cam.fov = c.camera.fov; cam.position.copy(pos); cam.lookAt(alvo); cam.updateProjectionMatrix();
  sol.position.set(alvo.x + 160, alvo.y + 260, alvo.z + 110); sol.target.position.copy(alvo); sol.target.updateMatrixWorld();
  Object.assign(sol.shadow.camera, { left: -60, right: 60, top: 60, bottom: -60, near: 10, far: 700 });
  sol.shadow.camera.updateProjectionMatrix();
  for (const p of c.pecas) poe(p, grupo);
  marcas(c.marcas, grupo);
  const vivas = particulas(c, nome === 'lado');
  sprites(vivas, grupo);
  r.render(s, cam);
  s.remove(grupo);
  return { particulas: vivas.length, marcas: c.marcas.length, pecas: c.pecas.length };
};
window.pronto = true;
</script></body></html>`;

(async () => {
  fs.mkdirSync(destino, { recursive: true });
  const br = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const page = await br.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: 2 });
  page.on('pageerror', (e) => console.log('PAGEERR', e.message));
  page.on('console', (c) => { if (c.type() === 'error') console.log('CONSOLE', c.text()); });
  await page.route('http://efeitos.local/**', (route) => {
    const p = new URL(route.request().url()).pathname;
    if (p === '/') return route.fulfill({ contentType: 'text/html', body: PAGINA });
    if (p === '/three.module.js') return route.fulfill({ contentType: 'text/javascript', body: fs.readFileSync(THREE) });
    if (p === '/cena.json') return route.fulfill({ contentType: 'application/json', body: fs.readFileSync(cena) });
    if (p === '/efeitos.json') return route.fulfill({ contentType: 'application/json', body: DADOS });
    const t = p.match(/^\/tex\/(efeito_[a-z]+\.png)$/);
    if (t) return route.fulfill({ contentType: 'image/png', body: fs.readFileSync(path.join(texturas, t[1])) });
    return route.fulfill({ status: 404, body: '' });
  });
  await page.goto('http://efeitos.local/');
  await page.waitForFunction(() => window.pronto === true, null, { timeout: 180000 });
  const CENAS = (process.env.CENAS || 'deriva,turbo,estouro,lado').split(',');
  for (const nome of CENAS) {
    const info = await page.evaluate((n) => window.foto(n), nome);
    const arq = path.join(destino, 'porto-efeitos-' + nome + '.png');
    await page.screenshot({ path: arq });
    console.log('ok', arq, JSON.stringify(info));
  }
  await br.close();
})();
