// Renders the frames printed by tests/test_livro.lua (@@QUADRO name@@caption@@3D@@{..}@@GUI@@[..]@@FIM@@) into PNGs:
// the 3D desk scene and the ScreenGuis on a phone held sideways (800x360 points, 2x pixels), plus a contact sheet.
//
// usage (from the project folder):
//   node tests/render_livro.js <test output> <art folder (livro_*.png)> <fonts folder> <output folder>
// The art folder holds the PNGs tools/arte_livro.py drew; data/imagens.json maps them to their rbxassetid.
// Optional: CABELOS=<folder> holds the hair thumbnails (<asset id>.png) for rbxthumb:// images.
// Optional: SO=<regex> renders only the frames whose name matches; SEM=Fechar,Dica,mini leaves those boxes/parts out
// (mini: the desk miniature)
// (the marketing pictures: marketing/miniaturas.py).
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const [saida, arte, fontes, destino] = process.argv.slice(2);
// CABELOS=<folder with <asset id>.png>: the Roblox catalog thumbnails of the hairs (rbxthumb:// in the book)
const CABELOS = process.env.CABELOS || '';
if (!destino) { console.error('usage: node tests/render_livro.js <test output> <art folder> <fonts folder> <output folder>'); process.exit(2); }
const RAIZ = path.resolve(__dirname, '..');
const THREE = path.resolve(RAIZ, '../roblox-fazenda-amiga/tests/three.module.js');
const W = 800, H = 360;

const porId = {};
for (const [nome, v] of Object.entries(JSON.parse(fs.readFileSync(path.join(RAIZ, 'data/imagens.json'), 'utf8')))) {
  porId['rbxassetid://' + v.id] = path.join(arte, nome + '.png');
}
const quadros = [];
const re = /@@QUADRO (.*?)@@(.*?)@@3D@@(.*?)@@GUI@@(.*?)@@FIM@@/gs;
const texto = fs.readFileSync(saida, 'utf8');
let m;
const SO = process.env.SO ? new RegExp(process.env.SO) : null;
const SEM = new Set((process.env.SEM || '').split(',').filter(Boolean));
while ((m = re.exec(texto))) {
  if (SO && !SO.test(m[1])) continue;
  const d3 = JSON.parse(m[3]);
  if (d3.partes) d3.partes = d3.partes.filter((p) => !SEM.has(p.n) && !(p.mini && SEM.has('mini')));
  quadros.push({ nome: m[1], legenda: m[2], d3, gui: JSON.parse(m[4]).filter((b) => !SEM.has(b.n)) });
}
if (!quadros.length) { console.error('no frames in', saida); process.exit(1); }

const TIPOS = { '.html': 'text/html', '.js': 'text/javascript', '.png': 'image/png', '.ttf': 'font/ttf' };
function arquivo(url) {
  const p = decodeURIComponent(new URL(url).pathname);
  if (p === '/render.html') return path.join(__dirname, 'render_livro.html');
  if (p === '/three.module.js') return THREE;
  if (p.startsWith('/fonte/')) return path.join(fontes, path.basename(p));
  if (p.startsWith('/img/rbxthumb://')) { const id = (p.match(/id=(\d+)/) || [])[1]; return id && CABELOS ? path.join(CABELOS, id + '.png') : null; }
  if (p.startsWith('/img/')) return porId[p.slice(5)];
  return null;
}

(async () => {
  fs.mkdirSync(destino, { recursive: true });
  const br = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const page = await br.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: 2 });
  page.on('pageerror', (e) => console.log('PAGEERR', e.message));
  page.on('console', (c) => { if (c.type() === 'error' || c.type() === 'warning') console.log('CONSOLE', c.text()); });
  await page.route('http://livro.local/**', (route) => {
    const f = arquivo(route.request().url());
    if (!f || !fs.existsSync(f)) { console.log('MISSING', route.request().url()); return route.fulfill({ status: 404, body: '' }); }
    return route.fulfill({ status: 200, contentType: TIPOS[path.extname(f)] || 'application/octet-stream', body: fs.readFileSync(f) });
  });
  await page.goto('http://livro.local/render.html');
  await page.waitForFunction('window.pronto === true', null, { timeout: 60000 });
  const feitos = [];
  for (const q of quadros) {
    await page.setViewportSize({ width: q.d3.w || W, height: q.d3.h || H });
    await page.evaluate(([d3, gui]) => window.desenhar(d3, gui), [q.d3, q.gui]);
    const f = path.join(destino, `porto-livro-${q.nome}.png`);
    await page.locator('#tela').screenshot({ path: f });
    feitos.push({ f, q });
    console.log('wrote', f, q.gui.length, 'boxes');
  }
  // contact sheet: every frame with its caption, two per row, at 1x
  const cols = 2, cw = W, ch = H + 34;
  let html = `<html><body style="margin:0;background:#1b1410;width:${cols * cw + (cols + 1) * 16}px;font-family:'DejaVu Sans',sans-serif">`;
  html += `<div style="display:flex;flex-wrap:wrap;gap:16px;padding:16px">`;
  for (const { f, q } of feitos.filter((x) => (x.q.d3.w || W) === W && (x.q.d3.h || H) === H)) {
    const b64 = fs.readFileSync(f).toString('base64');
    html += `<div style="width:${cw}px;height:${ch}px;background:#000"><img src="data:image/png;base64,${b64}" style="width:${W}px;height:${H}px;display:block">` +
      `<div style="color:#f2e6cc;font-size:15px;padding:7px 10px">${q.nome} — ${q.legenda}</div></div>`;
  }
  html += '</div></body></html>';
  const folha = await br.newPage({ viewport: { width: cols * cw + (cols + 1) * 16, height: 400 }, deviceScaleFactor: 1 });
  await folha.setContent(html);
  await folha.screenshot({ path: path.join(destino, 'porto-livro-folha.png'), fullPage: true });
  console.log('wrote', path.join(destino, 'porto-livro-folha.png'));
  await br.close();
})();
