// download-wheels.mjs — mission Champion 2026-12-19 : récupère les wheels PyPI (onnx,
// protobuf, numpy) compatibles Python 3.13 Windows x64, SANS pip (le sandbox bloque les
// écritures temporaires de pip) — extraction ZIP faite ensuite par Expand-Archive.
import fs from 'node:fs';
import path from 'node:path';

const outDir = 'C:\\Users\\thoma\\Projets\\DeepSeekHarness\\AppliDeFolie\\.models\\wheels';
const rules = {
  onnx: (fn) => /(cp312|cp313)-abi3-win_amd64\.whl$/.test(fn),
  protobuf: (fn) => /(cp39|cp310|cp311|cp312|cp313)-abi3-win_amd64\.whl$/.test(fn),
  numpy: (fn) => /cp313-cp313-win_amd64\.whl$/.test(fn),
  ml_dtypes: (fn) => /cp313-cp313-win_amd64\.whl$/.test(fn),
};

fs.mkdirSync(outDir, { recursive: true });
for (const [pkg, ok] of Object.entries(rules)) {
  const meta = await (await fetch(`https://pypi.org/pypi/${pkg}/json`)).json();
  const url = meta.urls.find((u) => u.packagetype === 'bdist_wheel' && ok(u.filename))?.url;
  if (!url) throw new Error(`wheel introuvable pour ${pkg}`);
  const dest = path.join(outDir, path.basename(url));
  const res = await fetch(url);
  if (!res.ok) throw new Error(`HTTP ${res.status} pour ${url}`);
  const buf = Buffer.from(await res.arrayBuffer());
  fs.writeFileSync(dest, buf);
  console.log(`${path.basename(dest)} — ${(buf.length / 1048576).toFixed(1)} Mo`);
}
console.log('WHEELS-OK');
