const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
(async () => {
  const [glbDir, glbName, outDir, shotsJson] = process.argv.slice(2);
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage({ viewport: { width: 900, height: 900 } });
  p.on('console', m => console.log('console', m.text()));
  await p.route('http://local.test/**', async r => {
    const u = new URL(r.request().url()).pathname;
    let f;
    if (u.startsWith('/three/')) f = path.join(__dirname, 'node_modules', u);
    else if (u.startsWith('/glb/')) f = path.join(glbDir, path.basename(u));
    else f = path.join(__dirname, path.basename(u));
    const type = f.endsWith('.js') ? 'text/javascript' : f.endsWith('.glb') ? 'model/gltf-binary' : 'text/html';
    await r.fulfill({ body: fs.readFileSync(f), contentType: type });
  });
  await p.goto('http://local.test/view.html?glb=/glb/' + glbName);
  await p.waitForFunction('window.ready===true', null, { timeout: 120000 });
  for (const [n, [pos, look]] of Object.entries(JSON.parse(shotsJson))) {
    await p.evaluate(([a, c]) => window.shot(a, c), [pos, look]);
    await p.screenshot({ path: path.join(outDir, n + '.png') });
  }
  await b.close();
})();
