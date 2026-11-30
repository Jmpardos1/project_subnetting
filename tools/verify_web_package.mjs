import { createHash } from 'node:crypto';
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { join, resolve } from 'node:path';

const targetDir = resolve(process.argv[2] || 'dist');
const originalWasm = process.argv[3] ? resolve(process.argv[3]) : null;
const required = ['index.html', 'index.js', 'index.pck'];
for (const name of required) {
  if (!existsSync(join(targetDir, name))) throw new Error(`Falta ${name}`);
}

const files = readdirSync(targetDir);
if (files.some((name) => name.endsWith('.import'))) {
  throw new Error('El paquete público contiene metadatos .import de Godot');
}
const parts = files
  .filter((name) => /^index\.wasm\.part\d+$/.test(name))
  .sort((a, b) => Number(a.match(/\d+$/)[0]) - Number(b.match(/\d+$/)[0]));
if (parts.length === 0) throw new Error('No hay fragmentos WASM');

const js = readFileSync(join(targetDir, 'index.js'), 'utf8');
const hash = createHash('sha256');
let bytes = 0;
for (const name of parts) {
  const path = join(targetDir, name);
  const size = statSync(path).size;
  if (size > 8 * 1024 * 1024) throw new Error(`${name} supera 8 MiB`);
  if (!js.includes(`.${name.split('.').slice(1).join('.')}`)) throw new Error(`index.js no solicita ${name}`);
  const data = readFileSync(path);
  hash.update(data);
  bytes += data.length;
}
const combinedHash = hash.digest('hex');

if (originalWasm) {
  const expectedHash = createHash('sha256').update(readFileSync(originalWasm)).digest('hex');
  if (combinedHash !== expectedHash) throw new Error('Los fragmentos no reconstruyen el WASM original');
}

console.log(JSON.stringify({ ok: true, parts: parts.length, bytes, sha256: combinedHash }));
