// Prueba de extremo a extremo de los controles táctiles en la versión web (laboratorio de controles).
// Toques reales por CDP (Input.dispatchTouchEvent) sobre el lienzo del juego; se leen los registros
// "CR press / release / input / gain" que el juego imprime con ?debug=1.
// Uso: (cd build/web && python3 -m http.server 8765) y en otra terminal: node tools/web_controls_test.js
// Coordenadas para una pantalla de 844×390 (iPhone en horizontal). Tarda ~5 min con render por software.
const { chromium } = require('playwright');
const OUT = (process.env.OUT || '/tmp/court_riot_web_test') + '/';
require('fs').mkdirSync(OUT, {recursive: true});
(async () => {
  const b = await chromium.launch({args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']});
  const ctx = await b.newContext({viewport: {width: 844, height: 390}, deviceScaleFactor: 1, isMobile: true, hasTouch: true,
    recordVideo: {dir: OUT + 'video/', size: {width: 844, height: 390}}});
  const p = await ctx.newPage();
  const errs = [], logs = [];
  p.on('pageerror', e => errs.push('PAGEERROR: ' + e.message));
  p.on('console', m => { const t = m.text(); if (t.startsWith('CR ')) logs.push({t: Date.now(), s: t}); else if (m.type() === 'error') errs.push(t); });
  await p.goto((process.env.URL || 'http://localhost:8765/index.html') + '?debug=1');
  await p.waitForTimeout(22000);
  const cdp = await ctx.newCDPSession(p);
  let active = {};   // id -> [x,y]
  // Cada toque lleva su hora (como en un móvil, donde la pone el sistema): si no, Chrome lo fecharía
  // cuando el hilo principal (ocupado ~160 ms por fotograma con render por software) lo atiende.
  // Semántica de CDP para varios dedos: cada evento lleva SOLO los puntos que cambian (el que se apoya,
  // el que se mueve o el que se levanta), con su identificador.
  const send = async (type, ts, pts) => cdp.send('Input.dispatchTouchEvent', {type, timestamp: ts, touchPoints: pts});
  const now = () => Date.now() / 1000;
  const down = async (id, x, y, ts = now()) => { active[id] = [x, y]; await send('touchStart', ts, [{x, y, id}]); };
  const move = async (id, x, y, ts = now()) => { active[id] = [x, y]; await send('touchMove', ts, [{x, y, id}]); };
  const up = async (id, ts = now()) => { const q = active[id]; delete active[id]; await send('touchEnd', ts, [{x: q[0], y: q[1], id}]); };
  const tap = async (x, y, hold = 80, after = 900, id = 1) => { const t0 = now(); await down(id, x, y, t0); const w = hold - (Date.now() - t0 * 1000); if (w > 0) await p.waitForTimeout(w); await up(id, t0 + hold / 1000); await p.waitForTimeout(after); };
  const since = (i, re) => logs.slice(i).filter(l => re.test(l.s));
  const waitLog = async (re, ms, from = 0) => { const t0 = Date.now(); while (Date.now() - t0 < ms) { const h = since(from, re); if (h.length) return h[0]; await p.waitForTimeout(60); } return null; };
  const fps = async () => p.evaluate(() => new Promise(r => { let n = 0; const t0 = performance.now(); const f = () => { n++; if (performance.now() - t0 < 2000) requestAnimationFrame(f); else r(n / ((performance.now() - t0) / 1000)); }; requestAnimationFrame(f); }));
  const TIRAR = [761, 309], PASAR = [674, 333], JOY = [102, 290];
  const report = [];

  await tap(100, 246, 80, 1500);              // ENTRENAMIENTO (v0.4: menú en dos columnas)
  await p.screenshot({path: OUT + 'menu_entrenamiento.png'});
  await tap(110, 178, 80, 4000);              // LABORATORIO DE CONTROLES (columna LIBRE)
  await p.screenshot({path: OUT + 'lab_inicio.png'});
  const me = 'kai';
  // ¿quién tiene el balón? (según los últimos eventos)
  const holder = () => { for (let i = logs.length - 1; i >= 0; i--) { const s = logs[i].s; if (/^CR (score|out|rule)/.test(s)) return 'otro'; if (/^CR gain/.test(s)) return /"p": &?"[^"]*_kai"/.test(s) ? 'yo' : 'otro'; if (/^CR shot /.test(s)) return 'aire'; } return 'otro'; };
  const mateHasBall = async () => {
    for (let k = 0; k < 12; k++) {
      const h = holder();
      if (h === 'yo') { await tap(...PASAR, 80, 1500); continue; }
      if (h === 'otro') { await p.waitForTimeout(1800); if (holder() === 'otro') return true; }
      await p.waitForTimeout(700);
    }
    return holder() === 'otro';
  };
  const askAndGet = async () => {
    await mateHasBall();
    const i0 = logs.length;
    await tap(...TIRAR, 80, 0);              // PEDIR
    const g = await waitLog(/^CR gain \{ "p": &?"[^"]*_kai"/, 6000, i0);
    return g != null;
  };

  const phase = async (label) => {
    // A) pedir, recibir y tirar (pulsación nueva tras recibir; mantener = tiro)
    let ok = 0, tries = 3;
    for (let k = 0; k < tries; k++) {
      if (!(await askAndGet())) { report.push(`${label} A${k}: no llegó el pase`); continue; }
      await p.waitForTimeout(250);
      const i1 = logs.length;
      await tap(...TIRAR, 700, 0);
      const r = await waitLog(/^CR input .*(tiro|finta|bandeja|mate)/, 4000, i1) || await waitLog(/^CR input/, 1500, i1);
      report.push(`${label} A${k}: pedir→recibir→TIRAR 700 ms => ${r ? r.s : 'SIN RESULTADO'}`);
      if (r && /tiro|bandeja|mate/.test(r.s)) ok++;
      await p.waitForTimeout(2500);
    }
    report.push(`${label} A: ${ok}/${tries} tiros`);
    // B) PEDIR mantenido mientras llega el balón: no debe tirar ni fintar
    const mh = await mateHasBall();
    if (!mh) report.push(`${label} B: no se pudo devolver el balón al compañero (último: ${logs.slice(-3).map(l => l.s).join(' | ')})`);
    if (mh) {
      const i2 = logs.length;
      await down(1, ...TIRAR);
      const g = await waitLog(/^CR gain \{ "p": &?"[^"]*_kai"/, 6000, i2);
      await p.waitForTimeout(800);
      await up(1);
      await p.waitForTimeout(1500);
      const res = since(i2, /^CR (input|press|release|shot_start|fake)/).map(l => l.s);
      const bad = res.filter(s => /^CR (fake|shot_start)|^CR input .*(tiro|finta)/.test(s));
      report.push(`${label} B: PEDIR mantenido ${g ? 'recibió' : 'NO recibió'}; disparos o fintas no pedidos: ${bad.length} [${res.join(' | ')}]`);
    }
    // C) fintas repetidas (toque de 60 ms) con el balón
    if (holder() !== 'yo') await askAndGet();
    await p.waitForTimeout(400);
    const i3 = logs.length;
    for (let k = 0; k < 5; k++) await tap(...TIRAR, 60, 900);
    await p.waitForTimeout(800);
    const fk = since(i3, /^CR input/).map(l => l.s);
    report.push(`${label} C duraciones: ` + since(i3, /^CR release/).map(l => (l.s.match(/"ms": (\d+).*"ms_motor": (-?\d+)/) || []).slice(1).join('/')).join(', ') + ' (navegador/motor, ms)');
    report.push(`${label} C: 5 toques cortos => ${fk.filter(s => /finta/.test(s)).length} fintas; resultados: ${fk.join(' | ')}`);
    // D) moverse con el joystick mientras se pulsa: finta y luego tiro, sin soltar el joystick
    if (holder() !== 'yo') await askAndGet();
    await p.waitForTimeout(400);
    const i4 = logs.length;
    await down(0, ...JOY); await move(0, JOY[0] + 30, JOY[1] - 25);
    await p.waitForTimeout(300);
    await tap(...TIRAR, 60, 900);
    await move(0, JOY[0] - 30, JOY[1] - 25);
    await tap(...TIRAR, 700, 900);
    await up(0);
    await p.waitForTimeout(1500);
    const mv = since(i4, /^CR input/).map(l => l.s);
    report.push(`${label} D: moviendo el joystick, toque corto + mantener => ${mv.join(' | ')}`);
    await p.waitForTimeout(2500);
  };

  report.push('FPS del navegador (normal): ' + (await fps()).toFixed(1));
  await phase('normal');
  await p.screenshot({path: OUT + 'lab_normal.png'});
  await cdp.send('Emulation.setCPUThrottlingRate', {rate: 4});
  report.push('FPS del navegador (CPU x4 más lenta): ' + (await fps()).toFixed(1));
  await phase('lento');
  await p.screenshot({path: OUT + 'lab_lento.png'});
  await cdp.send('Emulation.setCPUThrottlingRate', {rate: 1});
  // balance de pulsaciones: cada pulsación aceptada debe tener exactamente un resultado
  const press = logs.filter(l => /^CR press/.test(l.s)).map(l => l.s);
  const inputs = logs.filter(l => /^CR input/.test(l.s)).map(l => l.s);
  const idOf = s => (s.match(/'id': (\d+)|"id": (\d+)/) || []).slice(1).find(Boolean);
  const byId = {};
  for (const s of inputs) { const id = idOf(s); (byId[id] = byId[id] || []).push(s); }
  let lost = 0, dup = 0, ign = 0;
  for (const s of press) { const id = idOf(s); if (/"ok": false/.test(s)) { ign++; continue; } const n = (byId[id] || []).length; if (n === 0) lost++; if (n > 1) dup++; }
  report.push(`TOTAL: ${press.length} pulsaciones, ${inputs.length} resultados, perdidas ${lost}, duplicadas ${dup}, ignoradas ${ign}`);
  console.log(report.join('\n'));
  console.log('--- muestra de registro ---');
  console.log(logs.filter(l => /^CR (press|release|input)/.test(l.s)).slice(0, 30).map(l => l.s).join('\n'));
  console.log('errores:', errs.length ? errs.slice(0, 5).join('\n') : 'ninguno');
  require('fs').writeFileSync(OUT + 'weblab_log.txt', logs.map(l => l.t + ' ' + l.s).join('\n'));
  await ctx.close();
  await b.close();
})();
