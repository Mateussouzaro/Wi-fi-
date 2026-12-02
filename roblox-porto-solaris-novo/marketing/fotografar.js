// Renders marketing/cena.html (the game's look rebuilt in three.js, with the title) into the icon and the thumbnails.
// Usage: node marketing/fotografar.js <folder with node_modules/three (0.160)> <output folder>
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
(async () => {
  const [mods, saida] = process.argv.slice(2);
  fs.mkdirSync(saida, { recursive: true });
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  for (const [modo, w, h, nome] of [['icone', 512, 512, 'icone_512.png'], ['capa', 1920, 1080, 'miniatura_encontro.png'], ['praia', 1920, 1080, 'miniatura_praia.png']]) {
    const p = await b.newPage({ viewport: { width: w, height: h } });
    p.on('console', m => { if (m.type() === 'error') console.log('console', m.text()); });
    p.on('pageerror', e => console.log('erro', e.message));
    await p.route('http://local.test/**', async r => {
      const u = new URL(r.request().url()).pathname;
      const f = u.startsWith('/three/') ? path.join(mods, 'node_modules', u) : path.join(__dirname, path.basename(u));
      await r.fulfill({ body: fs.readFileSync(f), contentType: f.endsWith('.js') ? 'text/javascript' : 'text/html' });
    });
    await p.goto('http://local.test/cena.html?modo=' + modo, { waitUntil: 'commit' }); // the module's top-level await renders before 'load'
    await p.waitForFunction('window.ready===true', null, { timeout: 300000 });
    await p.screenshot({ path: path.join(saida, nome) });
    console.log('ok', nome);
    await p.close();
  }
  await b.close();
})();
