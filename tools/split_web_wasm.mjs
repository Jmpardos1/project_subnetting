import { existsSync, mkdirSync, readFileSync, renameSync, rmSync, writeFileSync } from 'node:fs';
import { basename, dirname, join, resolve } from 'node:path';

const targetDir = resolve(process.argv[2] || 'dist');
const baseName = process.argv[3] || 'index';
const wasmPath = join(targetDir, `${baseName}.wasm`);
const jsPath = join(targetDir, `${baseName}.js`);
const chunkSize = 8 * 1024 * 1024;

if (!existsSync(wasmPath)) {
  throw new Error(`No existe ${wasmPath}`);
}

mkdirSync(targetDir, { recursive: true });
const wasm = readFileSync(wasmPath);
const chunkNames = [];
for (let offset = 0, index = 0; offset < wasm.length; offset += chunkSize, index += 1) {
  const name = `${baseName}.wasm.part${index + 1}`;
  const finalPath = join(targetDir, name);
  const temporaryPath = `${finalPath}.tmp`;
  writeFileSync(temporaryPath, wasm.subarray(offset, Math.min(offset + chunkSize, wasm.length)));
  renameSync(temporaryPath, finalPath);
  chunkNames.push(name);
}

let source = readFileSync(jsPath, 'utf8');
const original = "loadPromise = preloader.loadPromise(`${loadPath}.wasm`, size, true);";
const partSuffixes = chunkNames.map((name) => JSON.stringify(name.slice(baseName.length))).join(', ');
const replacement = `loadPromise = Promise.all([${partSuffixes}].map(function (suffix) { return preloader.loadPromise(\`${'${loadPath}'}\${suffix}\`, 0, false); })).then(function (parts) { return new Response(new Blob(parts, { type: 'application/wasm' }), { headers: [['content-type', 'application/wasm']] }); });`;
if (!source.includes(original)) {
  throw new Error(`${basename(jsPath)} no contiene el punto de carga esperado de Godot 4.3`);
}
source = source.replace(original, replacement);
writeFileSync(jsPath, source, 'utf8');
rmSync(wasmPath);

console.log(JSON.stringify({ targetDir, chunks: chunkNames.length, bytes: wasm.length }));
