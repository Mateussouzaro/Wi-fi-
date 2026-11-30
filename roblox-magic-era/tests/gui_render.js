// renders the boxes printed by shots.lua into PNGs (a phone held sideways, 800x360 points)
const { chromium } = require('playwright');
const fs = require('fs');
(async () => {
  const txt = fs.readFileSync(process.argv[2], 'utf8');
  const outDir = process.argv[3];
  const bgImg = process.argv[4] && fs.existsSync(process.argv[4]) ? 'data:image/png;base64,' + fs.readFileSync(process.argv[4]).toString('base64') : null;
  const W = 800, H = 360;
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
      const bg = b.bt >= 0.99 ? 'transparent' : b.bg.replace('rgb', 'rgba').replace(')', `,${(1 - b.bt).toFixed(2)})`);
      const fs2 = Math.max(6, Math.min(b.h * 0.62, Math.min(24, b.w / Math.max(1, b.t.length) * 1.75)));
      html += `<div style="position:absolute;left:${b.x}px;top:${b.y}px;width:${b.w}px;height:${b.h}px;background:${bg};color:${b.tc};font-size:${fs2}px;display:flex;align-items:center;justify-content:center;text-align:center;overflow:hidden;border-radius:${b.c==='TextButton'?8:5}px;${b.c==='TextButton'?'outline:1px solid rgba(255,255,255,.35);':''}font-weight:600;line-height:1.05">${b.t}</div>`;
    }
    html += '</body></html>';
    await page.setContent(html);
    await page.screenshot({ path: `${outDir}/magic-era-${nome}.png` });
    console.log('wrote', nome, boxes.length, 'boxes');
  }
  await br.close();
})();
