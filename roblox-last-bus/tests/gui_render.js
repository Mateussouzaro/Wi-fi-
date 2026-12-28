// Fotos aproximadas da interface do LAST BUS (Story: LASTBUS-TESTES): node tests/gui_render.js [filtro]
// Roda tests/fotos_ui.lua no simulador (a interface de verdade, montada pelos módulos do aparelho), desenha as caixas no Chromium e grava
// production/qa/evidence/lastbus-ui-<tela>.png. Acusa todo texto que não cabe na própria caixa ("ESTOURO") e termina com erro.
// Aproximação: fontes livres do pacote npm @fontsource (FONTES=pasta) no lugar das do Roblox; altura da linha = TextSize, como no Roblox.
const { chromium } = require(process.env.PLAYWRIGHT || '/opt/node22/lib/node_modules/playwright');
const fs = require('fs'), path = require('path'), { execSync } = require('child_process');
const raiz = path.join(__dirname, '..'), saida = process.env.SAIDA || path.join(raiz, '../production/qa/evidence');
const filtro = process.argv[2] || '', FONTES = process.env.FONTES || '/tmp/lb-fontes';
const b64 = (f, t) => `data:${t};base64,${fs.readFileSync(f).toString('base64')}`;
if (!process.env.SEM_CONVERTER) execSync('bash tests/converter.sh', { cwd: raiz });
let txt;
try { txt = execSync(`${process.env.RODA || 'node tests/run_t.js'} ${process.env.SHOTS || 'tests/fotos_ui.lua'}`, { cwd: raiz, maxBuffer: 1 << 30, env: { ...process.env, FILTRO: filtro } }).toString(); }
catch (e) { console.log(String(e.stdout).replace(/@@FOTO@@.*?@@FIM@@/gs, '').slice(0, 3000)); process.exit(1); }
// fonte do Roblox -> [família, pasta, soma das medidas verticais (altura da linha / tamanho do em), pesos]
const FAM = { Highway: ['Overpass', 'overpass', 1.268, 600], Arcade: ['Press Start 2P', 'press-start-2p', 1.0, 400], Oswald: ['Oswald', 'oswald', 1.482, 400], PermanentMarker: ['Permanent Marker', 'permanent-marker', 1.46, 400] };
let css = '*{box-sizing:border-box}';
for (const [, [nome, pasta, , peso]] of Object.entries(FAM)) {
  const f = path.join(FONTES, 'node_modules/@fontsource', pasta, 'files', `${pasta}-latin-${peso}-normal.woff2`);
  if (fs.existsSync(f)) css += `@font-face{font-family:'${nome}';src:url(${b64(f, 'font/woff2')})}`; else console.log('sem a fonte', f);
}
// imagens da interface: id -> arquivo local e tamanho em pontos
const IMG = {}, TAM = {};
const envios = JSON.parse(fs.readFileSync(path.join(raiz, 'assets/interface/envios.json')));
for (const [arq, e] of Object.entries(envios)) {
  const f = path.join(raiz, 'assets/interface', arq);
  if (!fs.existsSync(f)) continue;
  IMG[e.id] = f;
  const b = fs.readFileSync(f); TAM[e.id] = [b.readUInt32BE(16), b.readUInt32BE(20)]; // cabeçalho do PNG
}
const cache = {};
const url = id => { if (!IMG[id]) return null; return cache[id] ||= b64(IMG[id], IMG[id].endsWith('png') ? 'image/png' : 'image/jpeg'); };
const esc = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;');
const rico = s => String(s).replace(/<font color="(#[0-9A-Fa-f]{6})">/g, '<b style="font-weight:inherit;color:$1">').replace(/<\/font>/g, '</b>'); // RichText do Roblox (o jogo já escapa & < >)
const rgba = (c, a) => c.replace('rgb(', 'rgba(').replace(')', `,${a.toFixed(3)})`);
const grau = b => `${90 + (b.gr || 0)}deg`;
const desvio = (b, t) => t * 100 + (b.go ? (Math.abs(b.gr || 0) % 180 === 90 ? b.go[1] : b.go[0]) * 100 : 0);
function caixa(b) {
  const a = 1 - b.bt, estilo = [`left:${b.x}px;top:${b.y}px;width:${b.w}px;height:${b.h}px`];
  if (b.rot) estilo.push(`transform:rotate(${b.rot}deg)`);
  if (b.cr) estilo.push(`border-radius:${b.cr}px`);
  if (b.clip) estilo.push('overflow:hidden');
  if (b.op !== undefined) estilo.push(`opacity:${b.op}`);
  const gc = b.gc && `linear-gradient(${grau(b)},${b.gc.map(([t, c]) => `${c} ${desvio(b, t)}%`).join(',')})`;
  if (a > 0.001 && b.bg) {
    if (b.gt) estilo.push(`background-image:linear-gradient(${grau(b)},${b.gt.map(([t, v]) => `${rgba(b.bg, a * (1 - v))} ${desvio(b, t)}%`).join(',')})`);
    else estilo.push(`background-color:${rgba(b.bg, a)}`);
    if (gc && !b.gt && a > 0.99) estilo.push(`background-image:${gc};background-blend-mode:multiply`);
  }
  if (b.st && !b.st.txt && b.st.a > 0.01) estilo.push(`box-shadow:0 0 0 ${b.st.t}px ${rgba(b.st.c, b.st.a)}`);
  let dentro = '';
  const id = b.im && (b.im.match(/(\d+)$/) || [])[1], u = id && url(id);
  if (u) {
    const branco = /^rgb\(255, ?255, ?255\)$/.test(b.ic); // sem tinta: o transparente da imagem continua transparente
    const tile = b.sc.includes('Tile') && b.ti;
    let tam = tile ? `${b.ti[0]}px ${b.ti[1]}px` : b.sc.includes('Crop') ? 'cover' : b.sc.includes('Fit') ? 'contain' : '100% 100%', pos = tile ? '0 0' : 'center', caixaImg = 'inset:0';
    if (b.re) { // recorte de atlas (ImageRect); Fit mantém a proporção do recorte
      const [ox, oy, rw, rh] = b.re, fit = b.sc.includes('Fit'), k = Math.min(b.w / rw, b.h / rh), w = fit ? rw * k : b.w, h = fit ? rh * k : b.h, kx = w / rw, ky = h / rh;
      caixaImg = `left:${(b.w - w) / 2}px;top:${(b.h - h) / 2}px;width:${w}px;height:${h}px`;
      tam = `${TAM[id][0] * kx}px ${TAM[id][1] * ky}px`; pos = `${-ox * kx}px ${-oy * ky}px`;
    }
    const rep = tile ? 'repeat' : 'no-repeat';
    dentro += `<div style="${caixaImg};opacity:${1 - b.it};border-radius:inherit;${branco ? `background:url(${u}) ${pos}/${tam} ${rep}` : `background:url(${u}) ${pos}/${tam} ${rep} ${b.ic};background-blend-mode:multiply;-webkit-mask:url(${u}) ${pos}/${tam} ${rep}`}"></div>`;
  } else if (id) console.log('imagem sem arquivo local:', id, b.n);
  if (b.tx !== undefined) {
    const fam = FAM[(b.tf || '').replace('Font.', '')] || FAM.Oswald;
    const al = b.xa.includes('Left') ? 'flex-start' : b.xa.includes('Right') ? 'flex-end' : 'center', va = b.ya.includes('Top') ? 'flex-start' : b.ya.includes('Bottom') ? 'flex-end' : 'center';
    const nome = `font-family:'${fam[0]}';font-size:${b.ts / fam[2]}px;line-height:${b.ts * b.lh}px;color:${rgba(b.tc, 1 - b.tt)};text-align:${al === 'center' ? 'center' : al === 'flex-end' ? 'right' : 'left'};white-space:${b.wr ? 'pre-wrap' : 'pre'}`;
    let extra = b.tk ? `;text-shadow:0 0 2px ${rgba(b.tk[0], b.tk[1])},0 0 3px ${rgba(b.tk[0], b.tk[1])}` : '';
    if (b.st && b.st.txt) extra += `;-webkit-text-stroke:${b.st.t * 2}px ${rgba(b.st.c, b.st.a)};paint-order:stroke fill`;
    if (b.gt) extra += `;-webkit-mask-image:linear-gradient(${grau(b)},${b.gt.map(([t, v]) => `rgba(0,0,0,${1 - v}) ${desvio(b, t)}%`).join(',')})`;
    if (b.tr) extra += ';overflow:hidden;text-overflow:ellipsis;max-width:100%';
    dentro += `<div style="inset:0;display:flex;align-items:${va};justify-content:${al}"><span class="${b.tr || b.tt > 0.95 ? '' : 't'}" data-n="${esc(b.n)}" style="${nome}${extra}">${b.rt ? rico(b.tx) : esc(b.tx)}</span></div>`;
  }
  return `<div style="${estilo.join(';')}">${dentro}${b.c.map(caixa).join('')}${b.rola ? '<div style="right:0;top:0;width:5px;height:40%;background:#5c4020;border-radius:3px"></div>' : ''}</div>`;
}
const fundoArq = f => { const p = path.isAbsolute(f) ? f : path.join(raiz, '../production/qa/evidence', f); return fs.existsSync(p) ? `url(${b64(p, p.endsWith('png') ? 'image/png' : 'image/jpeg')}) center/cover` : '#0c090b'; };
(async () => {
  const br = await chromium.launch();
  const page = await br.newPage({ deviceScaleFactor: 2 });
  let n = 0, estouros = 0;
  for (const m of txt.matchAll(/@@FOTO@@([^@]+)@@(.*?)@@FIM@@/gs)) {
    const [nome, fundo] = m[1].split('|');
    if (filtro && !nome.includes(filtro)) continue;
    const f = JSON.parse(m[2]);
    await page.setViewportSize({ width: f.W, height: f.H });
    const barra = `<div style="left:16px;top:7px;width:44px;height:44px;border-radius:50%;background:rgba(18,18,21,.7);border:1px solid rgba(255,255,255,.18)"></div><div style="left:72px;top:7px;width:44px;height:44px;border-radius:50%;background:rgba(18,18,21,.7);border:1px solid rgba(255,255,255,.18)"></div>`;
    await page.setContent(`<style>${css} div{position:absolute}</style><body style="margin:0;width:${f.W}px;height:${f.H}px;overflow:hidden;position:relative;background:${fundo ? fundoArq(fundo) : 'linear-gradient(#7d8288,#a48e74 46%,#5b5a56 47%,#3f4042)'}">${f.telas.map(t => `<div style="left:${t.x}px;top:${t.y}px;right:${t.x}px;bottom:0">${t.c.map(caixa).join('')}</div>`).join('')}${f.placa ? '' : barra}</body>`);
    await page.evaluate(() => document.fonts.ready);
    const ruins = await page.evaluate(() => [...document.querySelectorAll('span.t')].filter(s => { const c = s.parentElement; return s.offsetWidth > c.offsetWidth + 1.5 || s.offsetHeight > c.offsetHeight + Math.max(3, parseFloat(getComputedStyle(s).lineHeight) * 0.3); }).map(s => `${s.dataset.n}: "${s.textContent.slice(0, 50)}" ${s.offsetWidth}x${s.offsetHeight} em ${s.parentElement.offsetWidth}x${s.parentElement.offsetHeight}`));
    for (const r of ruins) { estouros++; console.log('ESTOURO', nome, r); }
    const arq = path.join(saida, `lastbus-ui-${nome}.png`);
    await page.screenshot({ path: arq });
    n++;
    console.log('gravou', path.basename(arq));
  }
  await br.close();
  if (!n) { console.log(txt.slice(-4000)); process.exit(1); }
  console.log(`${n} fotos, ${estouros} textos que não cabem`);
  process.exit(estouros ? 2 : 0);
})();
