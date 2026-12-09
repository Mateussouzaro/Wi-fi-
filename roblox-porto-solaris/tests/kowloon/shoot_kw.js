const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage({ viewport: { width: 1280, height: 720 } });
  p.on('console', m => { if (m.type() === 'error') console.log('console', m.text()); });
  await p.goto('http://localhost:8777/render_kw.html');
  await p.waitForFunction('window.ready===true', null, { timeout: 600000 });
  const shots = JSON.parse(process.argv[2]);
  for (const [n, [pos, look, fov]] of Object.entries(shots)) {
    await p.evaluate(([a, c, f]) => window.shot(a, c, f), [pos, look, fov]);
    await p.screenshot({ path: `kw_${n}.png` });
  }
  await b.close();
})();
