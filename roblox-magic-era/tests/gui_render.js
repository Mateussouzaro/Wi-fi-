// renders the boxes printed by shots.lua into PNGs (a phone held sideways, 800x360 points)
const { chromium } = require('playwright');
const fs = require('fs');
(async () => {
  const txt = fs.readFileSync(process.argv[2], 'utf8');
  const outDir = process.argv[3];
  const bgImg = process.argv[4] && fs.existsSync(process.argv[4]) ? 'data:image/png;base64,' + fs.readFileSync(process.argv[4]).toString('base64') : null;
  const W = 800, H = 360;
  // rbxassetid -> the local PNG of the visual pack (so the preview shows the real pictures)
  const ids = JSON.parse(fs.readFileSync(__dirname + '/../data/imagens.json', 'utf8'));
  const listaPath = process.argv[5];
  const lista = listaPath && fs.existsSync(listaPath) ? JSON.parse(fs.readFileSync(listaPath, 'utf8')) : {};
  const porId = {};
  for (const [nome, id] of Object.entries(ids)) if (lista[nome]) porId['rbxassetid://' + id] = 'data:image/png;base64,' + fs.readFileSync(lista[nome].arquivo).toString('base64');
  const re = /@@(DUMP_[A-Z0-9]+)@@(\[.*?\])@@END@@/gs;
  const br = await chromium.launch();
  const page = await br.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: 2 });
  let m;
  while ((m = re.exec(txt))) {
    const nome = m[1].replace('DUMP_', '').toLowerCase();
    const boxes = JSON.parse(m[2]);
    boxes.sort((a, b) => a.z - b.z);
    const fundo = nome.startsWith('cer') ? 'radial-gradient(#5a4020,#1a1020 70%)' : (bgImg ? `url(${bgImg}) center/cover` : 'linear-gradient(#7fb0e0,#4a7a40)');
    let html = `<html><body style="margin:0;width:${W}px;height:${H}px;position:relative;overflow:hidden;background:${fundo};font-family:Arial,sans-serif">`;
    for (const b of boxes) {
      if (b.c === 'ImageLabel' && !(b.img && porId[b.img])) continue;
      const bg = b.bt >= 0.99 ? 'transparent' : b.bg.replace('rgb', 'rgba').replace(')', `,${(1 - b.bt).toFixed(2)})`);
      const fs2 = Math.max(6, Math.min(b.h * 0.62, Math.min(24, b.w / Math.max(1, b.t.length) * 1.75)));
      if (b.c === 'ImageLabel' && b.img && porId[b.img]) {
        const fit = b.st.includes('Crop') ? 'cover' : (b.st.includes('Stretch') ? 'fill' : 'contain');
        const tint = b.ic !== 'rgb(255,255,255)' ? `filter:drop-shadow(0 0 0 ${b.ic});` : '';
        html += `<img src="${porId[b.img]}" style="position:absolute;left:${b.x}px;top:${b.y}px;width:${b.w}px;height:${b.h}px;object-fit:${fit};opacity:${(1 - b.it).toFixed(2)};border-radius:6px;${b.ic !== 'rgb(255,255,255)' ? 'mix-blend-mode:normal;' : ''}">`;
        if (b.ic !== 'rgb(255,255,255)') html += `<div style="position:absolute;left:${b.x}px;top:${b.y}px;width:${b.w}px;height:${b.h}px;background:${b.ic};mix-blend-mode:multiply;opacity:${(1 - b.it).toFixed(2)};border-radius:6px"></div>`;
        continue;
      }
      html += `<div style="position:absolute;left:${b.x}px;top:${b.y}px;width:${b.w}px;height:${b.h}px;background:${bg};color:${b.tc};font-size:${fs2}px;display:flex;align-items:center;justify-content:center;text-align:center;overflow:hidden;border-radius:${b.c==='TextButton'?8:5}px;${b.c==='TextButton'?'outline:1px solid rgba(255,255,255,.35);':''}font-weight:600;line-height:1.05">${b.t}</div>`;
    }
    html += '</body></html>';
    await page.setContent(html);
    await page.screenshot({ path: `${outDir}/magic-era-${nome}.png` });
    console.log('wrote', nome, boxes.length, 'boxes');
  }
  await br.close();
})();
