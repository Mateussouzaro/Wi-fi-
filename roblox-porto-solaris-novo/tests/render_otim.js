// The before/after images of the map cuts (tools/otimizar_mapa.py): tests/render_mapa.js as it is, with two
// changes made to its text here (each must match once, or this stops): a map part casts a shadow only when its
// CastShadow is on ("sombra" from tests/cena_otim.py; render_mapa casts every opaque part), and two more views of
// a downtown street (scene centred at 750 421.8 2250). Map lights, RenderFidelity (LOD), streaming and SurfaceGui
// distance are not drawn by this renderer: only the sun's shadows show a difference.
//   [VISTAS=cidade,chegada,rua,rua_alto] node tests/render_otim.js <scene.json> <output folder>
const fs = require('fs');
const path = require('path');
let src = fs.readFileSync(path.join(__dirname, 'render_mapa.js'), 'utf8');
function troca(a, b) {
  if (src.split(a).length !== 2) throw new Error('render_mapa.js mudou: ' + a);
  src = src.replace(a, b);
}
troca('m.castShadow = p.t < 0.5;', 'm.castShadow = p.t < 0.5 && p.sombra !== false;');
troca("    ['vitrine', ", "    ['rua', [-140, 6, 34], [100, 5, 34], 65, [500, 1400]],\n    ['rua_alto', [70, 70, 230], [0, 0, -40], 60, [500, 1400]],\n    ['vitrine', ");
new Function('require', '__dirname', 'process', src)(require, __dirname, process);
