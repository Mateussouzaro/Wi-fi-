// draws the interface icons (the same as the design on the canvas) as 256x256 PNGs with transparency
const { chromium } = require('playwright');
const out = process.argv[2];
const B = 'fill="none" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"';
const ICONES = {
  ic_album: `<g ${B}><path d="M2 4h6a4 4 0 0 1 4 4v13a3 3 0 0 0-3-3H2z"/><path d="M22 4h-6a4 4 0 0 0-4 4v13a3 3 0 0 1 3-3h7z"/></g>`,
  ic_renascer: `<g ${B}><path d="M3 12a9 9 0 0 1 15.5-6.2L21 8"/><path d="M21 3v5h-5"/><path d="M21 12a9 9 0 0 1-15.5 6.2L3 16"/><path d="M3 21v-5h5"/></g>`,
  ic_melhorias: `<g ${B}><path d="M13 2L4 14h7l-1 8 9-12h-7z"/></g>`,
  ic_base: `<g ${B}><path d="M3 10.5L12 3l9 7.5"/><path d="M5 9.5V21h14V9.5"/><path d="M10 21v-6h4v6"/></g>`,
  ic_missoes: `<g ${B}><rect x="5" y="4" width="14" height="18" rx="2"/><path d="M9 4V2.5h6V4"/><path d="M8.5 13l2.5 2.5 4.5-5"/></g>`,
  ic_trofeu: `<g fill="none" stroke="#FFD23F" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M8 4h8v5a4 4 0 0 1-8 0z"/><path d="M8 6H5a3 3 0 0 0 3 4M16 6h3a3 3 0 0 1-3 4"/><path d="M12 13v4M9 21h6M10 17h4v4h-4z"/></g>`,
  ic_trevo: `<g fill="none" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="round"><circle cx="9" cy="9" r="3.2"/><circle cx="15" cy="9" r="3.2"/><circle cx="9" cy="15" r="3.2"/><circle cx="15" cy="15" r="3.2"/><path d="M15.5 15.5l5 5"/></g>`,
  ic_moeda: `<circle cx="12" cy="12" r="10" fill="#FFD23F" stroke="#14161A" stroke-width="2"/><circle cx="12" cy="12" r="6.8" fill="none" stroke="#E0A800" stroke-width="1.6"/><path d="M14.4 9.6c0-1-1.1-1.8-2.4-1.8s-2.4.8-2.4 1.8 1.1 1.6 2.4 1.9 2.4.9 2.4 1.9-1.1 1.8-2.4 1.8-2.4-.8-2.4-1.8M12 6.3v1.5M12 15.7v1.5" fill="none" stroke="#14161A" stroke-width="1.8" stroke-linecap="round"/>`,
  ic_bola: `<circle cx="12" cy="12" r="9.5" fill="#FFFFFF" stroke="#14161A" stroke-width="2"/><path d="M12 7.5l3.8 2.8-1.5 4.5H9.7L8.2 10.3z" fill="#14161A" stroke="#14161A" stroke-width="1.4" stroke-linejoin="round"/><path d="M12 7.5V3M15.8 10.3l4.1-1.4M14.3 14.8l2.6 3.6M9.7 14.8l-2.6 3.6M8.2 10.3L4.1 8.9" fill="none" stroke="#14161A" stroke-width="2" stroke-linecap="round"/>`,
  ic_parar: `<path d="M8 2.5h8l5.5 5.5v8L16 21.5H8L2.5 16V8z" fill="#FFFFFF" stroke="#14161A" stroke-width="2.2" stroke-linejoin="round"/><rect x="8" y="8" width="8" height="8" rx="1" fill="#E5313B"/>`,
  ic_agulha: `<path d="M3 4l20 8-20 8z" fill="#FFFFFF" stroke="#14161A" stroke-width="2.6" stroke-linejoin="round"/>`,
  ic_estrela: `<path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1L3.2 9.5l6.1-.9z" fill="#4FB3FF" stroke="#14161A" stroke-width="1.6" stroke-linejoin="round"/>`,
  ic_presente: `<g ${B}><rect x="3" y="8" width="18" height="5" rx="1"/><path d="M5 13v8h14v-8M12 8v13"/><path d="M12 8c-1.5-3-5-3.5-5-1.2C7 8 9.5 8 12 8c2.5 0 5 0 5-1.2C17 4.5 13.5 5 12 8z"/></g>`,
  ic_musica: `<g ${B}><path d="M9 18V5l11-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="17" cy="16" r="3"/></g>`,
};
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 256, height: 256 } });
  for (const [nome, svg] of Object.entries(ICONES)) {
    // a dark outline behind the white icons, so they read on any colour (like the text stroke)
    const sombra = svg.includes('stroke="#FFFFFF"') ? svg.replace(/stroke="#FFFFFF"/g, 'stroke="#14161A"').replace(/stroke-width="2.4"/g, 'stroke-width="4.6"') : '';
    await p.setContent(`<html><body style="margin:0;background:transparent"><svg width="256" height="256" viewBox="-1 -1 26 26" xmlns="http://www.w3.org/2000/svg">${sombra}${svg}</svg></body></html>`);
    await p.screenshot({ path: `${out}/${nome}.png`, omitBackground: true });
  }
  await b.close();
  console.log('ok', Object.keys(ICONES).length);
})();
