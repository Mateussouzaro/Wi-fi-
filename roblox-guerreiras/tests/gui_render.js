const { chromium } = require('playwright');
const fs = require('fs');
(async () => {
  const boxes = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
  const W = +process.argv[4] || 800, H = +process.argv[5] || 302;
  let html = `<html><body style="margin:0;width:${W}px;height:${H}px;position:relative;overflow:hidden;background:linear-gradient(#2a0d4a,#120424);font-family:Arial,sans-serif">`;
  html += `<div style="position:absolute;left:${W*0.35}px;top:${H*0.35}px;width:${W*0.3}px;height:${H*0.6}px;border:2px dashed #ff8ae6;color:#ff8ae6;font-size:12px;text-align:center">(3 guerreiras 3D no palco)</div>`;
  boxes.sort((a, b) => a.z - b.z);
  for (const b of boxes) {
    const bg = b.bt >= 0.99 ? 'transparent' : b.bg.replace('rgb', 'rgba').replace(')', `,${(1 - b.bt).toFixed(2)})`);
    const fs2 = Math.max(6, Math.min(b.h * 0.7, b.w / Math.max(1, b.t.length) * 1.7));
    html += `<div style="position:absolute;left:${b.x}px;top:${b.y}px;width:${b.w}px;height:${b.h}px;background:${bg};color:${b.tc};font-size:${fs2}px;line-height:${b.h}px;text-align:center;white-space:nowrap;overflow:hidden;border-radius:6px;${b.c==='TextButton'?'outline:1px solid rgba(255,255,255,.35);':''}">${b.t}</div>`;
  }
  html += '</body></html>';
  const br = await chromium.launch();
  const p = await br.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: 2 });
  await p.setContent(html);
  await p.screenshot({ path: process.argv[3] });
  await br.close();
})();
