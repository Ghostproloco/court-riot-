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
s = s.replace("const engine = new Engine(GODOT_CONFIG);", """const engine = new Engine(GODOT_CONFIG);
function loadPack() {
	return new Promise(function (resolve, reject) {
		const sc = document.createElement('script');
		sc.src = 'index.data.js';
		sc.onload = function () {
			const bin = atob(window.COURT_RIOT_PCK);
			window.COURT_RIOT_PCK = null;
			const out = new Uint8Array(bin.length);
			for (let i = 0; i < bin.length; i++) { out[i] = bin.charCodeAt(i); }
			resolve(out.buffer);
		};
		sc.onerror = function () { reject(new Error('No se pudo cargar index.data.js')); };
		document.head.appendChild(sc);
	});
}""", 1)
open(p, "w", encoding="utf-8").write(s)
PY
ls -la build/web
