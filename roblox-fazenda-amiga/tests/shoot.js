const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage({ viewport: { width: 1280, height: 720 } });
  p.on('console', m => { if (m.type() === 'error') console.log('console', m.text()); });
  const dir = __dirname;
  await p.route('http://local.test/**', async r => {
    const f = path.join(dir, path.basename(new URL(r.request().url()).pathname));
    const type = f.endsWith('.js') ? 'text/javascript' : f.endsWith('.json') ? 'application/json' : f.endsWith('.png') ? 'image/png' : 'text/html';
    await r.fulfill({ body: fs.readFileSync(f), contentType: type });
  });
  await p.goto('http://local.test/render.html');
  await p.waitForFunction('window.ready===true', null, { timeout: 180000 });
  const shots = JSON.parse(process.argv[2]);
  for (const [n, [pos, look, fov]] of Object.entries(shots)) {
    await p.evaluate(([a, c, f]) => window.shot(a, c, f), [pos, look, fov]);
    await p.screenshot({ path: path.join(process.argv[3], `${n}.png`) });
  }
  await b.close();
})();
