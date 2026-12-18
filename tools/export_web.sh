#!/usr/bin/env bash
# Exporta la versión web a build/web. Uso: tools/export_web.sh [ruta_a_godot]
set -euo pipefail
GODOT="${1:-godot}"
cd "$(dirname "$0")/.."
mkdir -p build/web
"$GODOT" --headless --path game --export-release "Web" ../build/web/index.html
# la descripción va justo después de <title> (lo pide el visor de artefactos de Claude)
python3 - <<'PY'
import re
p = "build/web/index.html"
s = open(p, encoding="utf-8").read()
m = re.search(r'<meta name="claude:search"[^>]*>', s)
if m:
    tag = m.group(0)
    s = s.replace(tag, "", 1)
    s = s.replace("</title>", "</title>\n\t\t" + tag, 1)
s = s.replace('<html lang="en">', '<html lang="es">', 1)
# El visor de artefactos no sirve archivos .pck: el paquete del juego va en base64 dentro de un .js
# (index.data.js) y se entrega al motor con su API preloadFile() antes de arrancar.
import base64, os
pck = open("build/web/index.pck", "rb").read()
with open("build/web/index.data.js", "w") as f:
    f.write("window.COURT_RIOT_PCK=\"" + base64.b64encode(pck).decode() + "\";\n")
os.remove("build/web/index.pck")
old = "engine.startGame({"
assert old in s
s = s.replace(old, """loadPack().then(function (buf) {
			return Promise.all([engine.init('index'), engine.preloadFile(buf, 'index.pck')]);
		}).then(function () {
			return engine.start({
			'args': ['--main-pack', 'index.pck'],""", 1)
s = s.replace("""		}).then(() => {
			setStatusMode('hidden');
		}, displayFailureNotice);""", """		});
		}).then(() => {
			setStatusMode('hidden');
		}, displayFailureNotice);""", 1)
# (v0.24) Barra de carga REAL: el paquete se baja con XMLHttpRequest para saber cuántos bytes llevan (si el
# visor no lo deja, se vuelve al <script> de antes con la barra indeterminada) y el motor (.wasm) informa con
# onProgress. Se muestran porcentaje y MB.
data_size = os.path.getsize("build/web/index.data.js")
s = s.replace("const engine = new Engine(GODOT_CONFIG);", """const CR_PROG = {pack: 0, packTotal: %d, wasm: 0, wasmTotal: (GODOT_CONFIG.fileSizes || {})['index.wasm'] || 0};
function crShowProgress() {
	const bar = document.getElementById('status-progress');
	const txt = document.getElementById('cr-load');
	const total = CR_PROG.packTotal + CR_PROG.wasmTotal;
	const done = Math.min(CR_PROG.pack, CR_PROG.packTotal) + Math.min(CR_PROG.wasm, CR_PROG.wasmTotal);
	if (bar && total > 0) { bar.max = total; bar.value = done; }
	if (txt && total > 0) {
		const pc = Math.floor(100 * done / total);
		txt.textContent = (pc >= 100 ? 'Arrancando el juego…' : 'Cargando COURT RIOT · ' + pc + ' %%') + '  (' + (done / 1048576).toFixed(1) + ' / ' + (total / 1048576).toFixed(1) + ' MB)';
	}
}
GODOT_CONFIG['onProgress'] = function (current, total) {
	if (total > 0) { CR_PROG.wasm = current; CR_PROG.wasmTotal = total; }
	crShowProgress();
};
const engine = new Engine(GODOT_CONFIG);
function crDecode(b64) {
	const bin = atob(b64);
	const out = new Uint8Array(bin.length);
	for (let i = 0; i < bin.length; i++) { out[i] = bin.charCodeAt(i); }
	return out.buffer;
}
function loadPackScript() {
	return new Promise(function (resolve, reject) {
		const sc = document.createElement('script');
		sc.src = 'index.data.js';
		sc.onload = function () {
			const buf = crDecode(window.COURT_RIOT_PCK);
			window.COURT_RIOT_PCK = null;
			CR_PROG.pack = CR_PROG.packTotal;
			crShowProgress();
			resolve(buf);
		};
		sc.onerror = function () { reject(new Error('No se pudo cargar index.data.js')); };
		document.head.appendChild(sc);
	});
}
function loadPack() {
	return new Promise(function (resolve, reject) {
		let xhr;
		try {
			xhr = new XMLHttpRequest();
			xhr.open('GET', 'index.data.js');
			xhr.responseType = 'text';
		} catch (e) {
			loadPackScript().then(resolve, reject);
			return;
		}
		xhr.onprogress = function (e) {
			CR_PROG.pack = e.loaded;
			if (e.lengthComputable && e.total > 0) { CR_PROG.packTotal = e.total; }
			crShowProgress();
		};
		xhr.onload = function () {
			const t = xhr.responseText || '';
			const a = t.indexOf('"');
			const b = t.lastIndexOf('"');
			if (xhr.status >= 400 || a < 0 || b <= a) {
				loadPackScript().then(resolve, reject);
				return;
			}
			CR_PROG.pack = CR_PROG.packTotal;
			crShowProgress();
			resolve(crDecode(t.substring(a + 1, b)));
		};
		xhr.onerror = function () { loadPackScript().then(resolve, reject); };
		xhr.send();
	});
}""" % data_size, 1)
s = s.replace('<progress id="status-progress"></progress>', '<progress id="status-progress"></progress>\n\t\t\t<div id="cr-load" style="position:absolute;left:0;right:0;top:calc(50% + 28px);text-align:center;color:#f2ede4;font:600 15px system-ui,sans-serif;letter-spacing:.04em">Cargando COURT RIOT…</div>', 1)
s = s.replace("""			'onProgress': function (current, total) {
				if (current > 0 && total > 0) {
					statusProgress.value = current;
					statusProgress.max = total;
				} else {
					statusProgress.removeAttribute('value');
					statusProgress.removeAttribute('max');
				}
			},""", """			'onProgress': GODOT_CONFIG['onProgress'],""", 1)
open(p, "w", encoding="utf-8").write(s)
PY
ls -la build/web
