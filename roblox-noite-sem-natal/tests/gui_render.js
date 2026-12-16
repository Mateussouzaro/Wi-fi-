// Capturas da interface da pesca (Story: WILD-PESCA): node tests/gui_render.js [filtro]   (da pasta do projeto)
// Roda tests/test_pesca_ui.lua no mock (layout igual ao do Roblox: Size/Position/AnchorPoint, UIScale, listas, grades, rolagem),
// desenha as caixas no Chromium (cantos, contornos, degradês multiplicados, fonte itálica pesada, emoji, recorte) sobre
// a foto da rua (roube-mapa-rua.png) e grava production/qa/evidence/roube-ui-<tela>-<celular|pc>.png.
// G3: SHOTS=tests/shots_g3.lua PREFIXO=roube-v2-g3- node tests/gui_render.js  (painéis das barracas e álbum).
// Pipeline adaptado de roblox-fazenda-amiga/tests/gui_render.js. Aproximação: a fonte é Inter (a do jogo é GothamSSm).
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), { execSync } = require('child_process');
const raiz = path.join(__dirname, '..');
const saida = path.join(raiz, '../production/qa/evidence');
const filtro = process.argv[2] || '';
execSync('python3 -I tests/luau2lua.py src tests/_lua', { cwd: raiz });
const txt = execSync('node tests/run_t.js ' + (process.env.SHOTS || 'tests/test_pesca_ui.lua'), { cwd: raiz, maxBuffer: 1 << 30 }).toString();
// FUNDO=arquivo.png troca a foto de fundo; IMAGENS="id=arquivo.png,..." desenha ImageLabels com rbxassetid://id
// (ScaleType Crop = cover, Fit = contain, senão esticada). Tela de carregamento (WILD-MARKETING):
// SHOTS=tests/test_carregamento.lua PREFIXO=wild-carregamento IMAGENS=124584692262924=marketing/capa/miniatura_1.png node tests/gui_render.js
const fundoPng = process.env.FUNDO ? path.resolve(raiz, process.env.FUNDO) : path.join(saida, 'wild-fatia-doca.png');
const dataUrl = f => `data:image/png;base64,${fs.readFileSync(f).toString('base64')}`;
const IMAGENS = {};
for (const par of (process.env.IMAGENS || '').split(',').filter(Boolean)) { const [id, arq] = par.split('='); IMAGENS[id] = dataUrl(path.resolve(raiz, arq)); }
const fundo = fs.existsSync(fundoPng) ? `url(data:image/png;base64,${fs.readFileSync(fundoPng).toString('base64')}) center/cover` : 'linear-gradient(#7fb0e0,#4a7a40)';
const esc = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;');
const rgba = (c, a) => c.replace('rgb(', 'rgba(').replace(')', `,${a.toFixed(3)})`);
const PESO = { 'FontWeight.Heavy': 900, 'FontWeight.Bold': 700, 'FontWeight.Medium': 500 };
function caixa(b) {
  const a = 1 - (b.bt ?? 0);
  let st = `position:absolute;left:${b.x}px;top:${b.y}px;width:${b.w}px;height:${b.h}px;box-sizing:border-box;`;
  if (b.rot) st += `transform:rotate(${b.rot}deg);`;
  if (b.cr) st += `border-radius:${b.cr}px;`;
  const texto = b.tx !== undefined;
  const gradTexto = texto && b.g && a < 0.01;
  if (b.gt && b.bg) {
    st += `background-image:linear-gradient(${90 + (b.gr ?? 0)}deg,${b.gt.map(([t, v]) => `${rgba(b.bg, a * (1 - v))} ${t * 100}%`).join(',')});`;
  } else if (a > 0.001 && b.bg) {
    st += `background-color:${rgba(b.bg, a)};`;
    if (b.g) st += `background-image:linear-gradient(${90 + b.g.r}deg,${b.g.p.map(([t, c]) => `${c} ${t * 100}%`).join(',')});background-blend-mode:multiply;`;
  }
  if (b.st && !b.st.txt && b.st.a > 0.01) st += `box-shadow:0 0 0 ${b.st.t}px ${rgba(b.st.c, b.st.a)};`;
  let inner = '';
  const id = b.im && (b.im.match(/(\d+)$/) || [])[1];
  if (id && IMAGENS[id]) {
    const tam = b.sc === 'ScaleType.Crop' ? 'cover' : b.sc === 'ScaleType.Fit' ? 'contain' : '100% 100%';
    inner = `<div style="position:absolute;inset:0;background:url(${IMAGENS[id]}) center/${tam} no-repeat;opacity:${1 - (b.it || 0)};border-radius:inherit"></div>`;
  }
  if (texto) {
    const ja = b.xa === 'TextXAlignment.Left' ? 'flex-start' : b.xa === 'TextXAlignment.Right' ? 'flex-end' : 'center';
    let ts = `display:flex;align-items:center;justify-content:${ja};text-align:${ja === 'center' ? 'center' : ja === 'flex-end' ? 'right' : 'left'};`;
    ts += `font-family:Inter,'Noto Color Emoji',sans-serif;font-size:${b.ts}px;font-weight:${PESO[b.fw] || 700};font-style:${b.fi ? 'italic' : 'normal'};`;
    ts += `color:${rgba(b.tc, 1 - (b.tt || 0))};line-height:1.12;white-space:${b.wr ? 'normal' : 'nowrap'};width:100%;height:100%;`;
    if (b.ys === 'TextYAlignment.Top') ts += 'align-items:flex-start;';
    if (b.st && b.st.txt) ts += `-webkit-text-stroke:${b.st.t * 2}px ${rgba(b.st.c, b.st.a)};paint-order:stroke fill;`;
    let span = esc(b.tx);
    if (gradTexto) span = `<span style="background-image:linear-gradient(${90 + b.g.r}deg,${b.g.p.map(([t, c]) => `${c} ${t * 100}%`).join(',')});-webkit-background-clip:text;background-clip:text;-webkit-text-fill-color:transparent;padding:0 .08em">${span}</span>`;
    inner = `<div style="${ts}">${span}</div>`;
  }
  let html = `<div style="${st}">${inner}</div>`;
  if (b.clip) html = `<div style="position:absolute;left:${b.clip[0]}px;top:${b.clip[1]}px;width:${b.clip[2]}px;height:${b.clip[3]}px;overflow:hidden"><div style="position:absolute;left:${-b.clip[0]}px;top:${-b.clip[1]}px">${html}</div></div>`;
  return html;
}
(async () => {
  const br = await chromium.launch();
  const re = /@@FOTO@@([^@]+)@@(\d+)@@(\d+)@@(.*?)@@FIM@@/gs;
  let m, n = 0;
  while ((m = re.exec(txt))) {
    const [, nome, W, H, json] = m;
    if (filtro && !nome.includes(filtro)) continue;
    const telas = JSON.parse(json);
    const page = await br.newPage({ viewport: { width: +W, height: +H }, deviceScaleFactor: +W < 1000 ? 2 : 1 });
    let html = `<html><body style="margin:0;width:${W}px;height:${H}px;position:relative;overflow:hidden;background:${nome === 'placar' ? '#0a1030' : fundo}">`;
    for (const t of telas) for (const b of t) html += caixa(b);
    html += '</body></html>';
    await page.setContent(html);
    await page.evaluate(() => document.fonts.ready);
    const arq = path.join(saida, `${process.env.PREFIXO ?? 'wild-pesca-'}${nome}.png`);
    await page.screenshot({ path: arq });
    await page.close();
    n++;
    console.log('gravou', path.relative(raiz, arq));
  }
  await br.close();
  if (!n) { console.log(txt.slice(-3000)); process.exit(1); }
})();
