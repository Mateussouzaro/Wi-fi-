// renders the parts printed by shot_templo.lua with three.js (boxes, cylinders on X, balls)
const { chromium } = require('playwright');
const fs = require('fs');
(async () => {
  const txt = fs.readFileSync(process.argv[2], 'utf8');
  const parts = JSON.parse(/@@PARTS@@(\[.*?\])@@END@@/s.exec(txt)[1]);
  const c = /@@CENTRO@@(.*?)@@END@@/.exec(txt)[1].split(',').map(Number);
  const three = fs.readFileSync(__dirname + '/../../roblox-guerreiras/tests/three.module.js', 'utf8');
  const html = `<html><body style="margin:0;background:#9cc4ea"><script type="module">
  const THREE = await import('data:text/javascript;base64,${Buffer.from(three).toString('base64')}');
  const parts = ${JSON.stringify(parts)}; const C = ${JSON.stringify(c)};
  const r = new THREE.WebGLRenderer({antialias:true}); r.setSize(800,450); document.body.appendChild(r.domElement);
  const s = new THREE.Scene(); s.background = new THREE.Color(0x9cc4ea);
  s.add(new THREE.HemisphereLight(0xffffff, 0x556633, 1.1)); const d = new THREE.DirectionalLight(0xffffff, 1.2); d.position.set(30,60,20); s.add(d);
  const g = new THREE.Mesh(new THREE.PlaneGeometry(400,400), new THREE.MeshLambertMaterial({color:0x5e8a3a})); g.rotation.x=-Math.PI/2; g.position.set(C[0], C[1]-3.2, C[2]); s.add(g);
  for (const p of parts) {
    let geo;
    if (p.sh.includes('Ball')) geo = new THREE.SphereGeometry(p.s[0]/2, 16, 12);
    else if (p.sh.includes('Cylinder')) { geo = new THREE.CylinderGeometry(p.s[1]/2, p.s[1]/2, p.s[0], 24); geo.rotateZ(Math.PI/2); }
    else geo = new THREE.BoxGeometry(p.s[0], p.s[1], p.s[2]);
    const neon = p.m.includes('Neon');
    const mat = new THREE.MeshLambertMaterial({color: new THREE.Color(p.c[0],p.c[1],p.c[2]), transparent: p.t>0, opacity: 1-p.t, emissive: neon? new THREE.Color(p.c[0],p.c[1],p.c[2]).multiplyScalar(0.7): 0x000000});
    const m = new THREE.Mesh(geo, mat);
    const R = p.r; const mm = new THREE.Matrix4().set(R[0],R[1],R[2],p.p[0], R[3],R[4],R[5],p.p[1], R[6],R[7],R[8],p.p[2], 0,0,0,1);
    m.applyMatrix4(mm); s.add(m);
  }
  const cam = new THREE.PerspectiveCamera(55, 800/450, 0.5, 1000);
  cam.position.set(C[0]-52, C[1]+26, C[2]-44); cam.lookAt(C[0]-8, C[1]+4, C[2]-6);
  r.render(s, cam); window.pronto = true;
  </script></body></html>`;
  const br = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] });
  const pg = await br.newPage({ viewport: { width: 800, height: 450 } });
  await pg.setContent(html); await pg.waitForFunction('window.pronto === true', null, { timeout: 60000 });
  await pg.screenshot({ path: process.argv[3] }); await br.close();
})();
