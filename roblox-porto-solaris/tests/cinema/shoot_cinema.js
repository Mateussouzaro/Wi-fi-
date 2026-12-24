const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage({ viewport: { width: 360, height: 640 } });
  await p.goto('http://localhost:8777/render_cinema.html');
  await p.waitForFunction('window.ready===true', null, { timeout: 60000 });
  const n = await p.evaluate(() => window.frame(0));
  require('fs').mkdirSync('clone_frames', { recursive: true });
  for (let i = 0; i < n; i++) {
    await p.evaluate((k) => window.frame(k), i);
    await p.screenshot({ path: `clone_frames/c_${String(i).padStart(2, '0')}.png` });
  }
  await b.close();
})();
