// Larguras dos caracteres das fontes da interface, em fração do TextSize (Story: LASTBUS-TESTES). Escreve tests/larguras_fontes.lua.
//   FONTES=pasta-com-node_modules node tools/interface/larguras.js
// Aproximações livres (OFL) das fontes do Roblox: Highway -> Overpass, Arcade -> Press Start 2P, Oswald -> Oswald, PermanentMarker -> Permanent Marker.
// No Roblox TextSize é a altura da linha: largura = avanço / (altura da linha em "em").
const { chromium } = require(process.env.PLAYWRIGHT || '/opt/node22/lib/node_modules/playwright');
const fs = require('fs'), path = require('path');
const FONTES = process.env.FONTES || '/tmp/lb-fontes';
const F = { Highway: ['overpass', 600, 1.268], Arcade: ['press-start-2p', 400, 1.0], Oswald: ['oswald', 400, 1.482], PermanentMarker: ['permanent-marker', 400, 1.46] };
const CHARS = [];
for (let i = 32; i < 127; i++) CHARS.push(i);
for (let i = 160; i < 256; i++) CHARS.push(i);
CHARS.push(0x2013, 0x2014, 0x2018, 0x2019, 0x201c, 0x201d, 0x2022, 0x2026, 0x2190, 0x2191, 0x2192, 0x2193, 0x00d7);
(async () => {
  const br = await chromium.launch(), page = await br.newPage();
  let css = '';
  for (const [n, [pasta, peso]] of Object.entries(F)) {
    const f = path.join(FONTES, 'node_modules/@fontsource', pasta, 'files', `${pasta}-latin-${peso}-normal.woff2`);
    css += `@font-face{font-family:'${n}';src:url(data:font/woff2;base64,${fs.readFileSync(f).toString('base64')})}`;
  }
  await page.setContent(`<style>${css}</style>${Object.keys(F).map(n => `<p style="font-family:'${n}'">aé</p>`).join('')}`);
  const r = await page.evaluate(async ([nomes, chars]) => {
    await Promise.all(nomes.map(n => document.fonts.load(`100px '${n}'`)));
    const c = document.createElement('canvas').getContext('2d'), o = {};
    for (const n of nomes) { c.font = `1000px '${n}'`; o[n] = chars.map(k => c.measureText(String.fromCodePoint(k)).width / 1000); }
    return o;
  }, [Object.keys(F), CHARS]);
  await br.close();
  let t = '-- gerado por tools/interface/larguras.js (largura por caractere, em fração do TextSize); usado só pelos testes. Story: LASTBUS-TESTES\nreturn {\n';
  for (const n of Object.keys(F)) t += `\t${n} = { ${CHARS.map((k, i) => `[${k}] = ${(r[n][i] / F[n][2]).toFixed(3)}`).join(', ')} },\n`;
  fs.writeFileSync(path.join(__dirname, '../../tests/larguras_fontes.lua'), t + '}\n');
  console.log('ok', Object.fromEntries(Object.keys(F).map(n => [n, (r[n][33] / F[n][2]).toFixed(3)])));
})();
