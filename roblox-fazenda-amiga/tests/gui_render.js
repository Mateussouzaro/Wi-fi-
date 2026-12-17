// renders the boxes printed by shots.lua into PNGs (a phone held sideways, 800x360 points)
const { chromium } = require('playwright');
const fs = require('fs');
(async () => {
  const txt = fs.readFileSync(process.argv[2], 'utf8');
  const outDir = process.argv[3];
  const bgImg = process.argv[4] && fs.existsSync(process.argv[4]) ? 'data:image/png;base64,' + fs.readFileSync(process.argv[4]).toString('base64') : null;
  const W = 800, H = 360;
  // rbxassetid -> the local PNG of the visual pack (so the preview shows the real pictures)
  const ids = JSON.parse(fs.readFileSync(__dirname + '/ui_ids.json', 'utf8'));
  const listaPath = process.argv[5];
  const lista = listaPath && fs.existsSync(listaPath) ? JSON.parse(fs.readFileSync(listaPath, 'utf8')) : {};
  const porId = {};
  for (const [nome, id] of Object.entries(ids)) if (lista[nome]) porId['rbxassetid://' + id] = 'data:image/png;base64,' + fs.readFileSync(lista[nome].arquivo).toString('base64');
  const re = /@@(DUMP_[A-Z0-9]+)@@(\[.*?\])@@END@@/gs;
  const br = await chromium.launch();
  const page0 = null;
  const page = await br.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: 2 });
  let m;
  while ((m = re.exec(txt))) {
    const nome = m[1].replace('DUMP_', '').toLowerCase();
    const boxes = JSON.parse(m[2]);
    boxes.sort((a, b) => a.z - b.z);
    const fundo = (bgImg ? `url(${bgImg}) center/cover` : 'linear-gradient(#7fb0e0,#4a7a40)');
    let html = `<html><body style="margin:0;width:${W}px;height:${H}px;position:relative;overflow:hidden;background:${fundo};font-family:Arial,sans-serif">`;
    for (const b of boxes) {
      if (b.c === 'ImageLabel' && !(b.img && porId[b.img])) continue;
      if (b.n === 'Brilho') continue; // the gleam: transparent except a moving band (UIGradient is not simulated here)
      const a = (1 - b.bt).toFixed(2);
      const rgba = (c, al) => c.replace('rgb', 'rgba').replace(')', ',' + al.toFixed(3) + ')');
      // a transparency gradient (UIGradient.Transparency): CSS stops along the rotation (0 = left to right)
      const gt = b.gt && b.bt < 0.99 ? `linear-gradient(${90 + (b.gr || 0)}deg, ${b.gt.map(([t, v]) => rgba(b.bg, (1 - b.bt) * (1 - v)) + ' ' + (t * 100) + '%').join(', ')})` : null;
      const bg = gt ? gt : b.bt >= 0.99 ? 'transparent' : (b.g1 ? `linear-gradient(${b.g1.replace('rgb', 'rgba').replace(')', ',' + a + ')')}, ${b.g2.replace('rgb', 'rgba').replace(')', ',' + a + ')')})` : b.bg.replace('rgb', 'rgba').replace(')', `,${a})`));
      const fs2 = Math.max(6, Math.min(b.h * 0.62, Math.min(24, b.w / Math.max(1, b.t.length) * 1.75)));
      if (b.c === 'ImageLabel' && b.img && porId[b.img]) {
        const fit = b.st.includes('Crop') ? 'cover' : ((b.st.includes('Stretch') || b.st.includes('Slice') || !b.st) ? 'fill' : 'contain'); // Roblox's default ScaleType is Stretch
        const tint = b.ic !== 'rgb(255,255,255)' ? `filter:drop-shadow(0 0 0 ${b.ic});` : '';
        // the picture, then its tint multiplied only where the picture is (mask), like ImageColor3
        const tintado = b.ic !== 'rgb(255,255,255)';
        html += `<div style="position:absolute;left:${b.x}px;top:${b.y}px;width:${b.w}px;height:${b.h}px;opacity:${(1 - b.it).toFixed(2)};isolation:isolate">`;
        if (tintado && fit === 'fill') html += `<canvas data-src="${b.img}" data-tint="${b.ic}" width="${Math.max(1, Math.round(b.w * 2))}" height="${Math.max(1, Math.round(b.h * 2))}" style="position:absolute;left:0;top:0;width:100%;height:100%"></canvas>`;
        else html += `<img src="${porId[b.img]}" style="position:absolute;left:0;top:0;width:100%;height:100%;object-fit:${fit}">`;
        html += `</div>`;
        continue;
      }
      html += `<div style="position:absolute;left:${b.x}px;top:${b.y}px;width:${b.w}px;height:${b.h}px;background:${bg};color:${b.tc};font-size:${fs2}px;display:flex;align-items:center;justify-content:center;text-align:center;overflow:hidden;border-radius:${b.c==='TextButton'?8:5}px;font-weight:800;line-height:1.05;-webkit-text-stroke:0.6px #0a080e;text-shadow:0 1px 0 #0a080e">${b.t}</div>`;
    }
    // tint the pictures like ImageColor3: multiply by the colour, keep the picture's alpha
    html += `<script>window.pronto = false; (() => { const IMGS = ${JSON.stringify(Object.fromEntries(Object.entries(porId).filter(([k]) => html.includes(k))))};
      const cs = [...document.querySelectorAll('canvas[data-src]')]; let falta = cs.length; if (!falta) window.pronto = true;
      for (const c of cs) { const im = new Image(); im.onload = () => { const x = c.getContext('2d');
        x.drawImage(im, 0, 0, c.width, c.height); x.globalCompositeOperation = 'multiply'; x.fillStyle = c.dataset.tint; x.fillRect(0, 0, c.width, c.height);
        x.globalCompositeOperation = 'destination-in'; x.drawImage(im, 0, 0, c.width, c.height); if (--falta === 0) window.pronto = true; };
        im.src = IMGS[c.dataset.src]; } })();</script>`;
    html += '</body></html>';
    if (!page._dbg) { page._dbg = 1; page.on('pageerror', e => console.log('PAGEERR', e.message)); page.on('console', m => console.log('CONSOLE', m.text())); }
    await page.setContent(html);
    await page.waitForFunction('window.pronto === true', null, { timeout: 30000 }).catch(() => {});
    await page.screenshot({ path: `${outDir}/craques-gui-${nome}.png` });
    console.log('wrote', nome, boxes.length, 'boxes');
  }
  await br.close();
})();
