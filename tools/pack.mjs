// Membuat PCK Godot (format v2) dan memotong mesin web resmi menjadi berkas siap unggah.
// Dipakai lokal (node tools/pack.mjs <template.zip> <dist>) dan saat deploy ke Cloudflare.
export function makePck(files) { // files: {path: Uint8Array}
  const enc = new TextEncoder(); files['.godot/global_script_class_cache.cfg'] = enc.encode('list=[]\n'); const names = Object.keys(files).sort(); let dir = 0; const es = names.map(n => { const p = enc.encode('res://' + n), l = p.length + (4 - p.length % 4) % 4; dir += 4 + l + 8 + 8 + 16 + 4; return { n, p, l }; });
  const base = Math.ceil((100 + dir) / 64) * 64; let off = 0; for (const e of es) { e.o = off; e.s = files[e.n].length; off += Math.ceil(e.s / 32) * 32; }
  const out = new Uint8Array(base + off), dv = new DataView(out.buffer); let q = 0; const u32 = v => { dv.setUint32(q, v, true); q += 4; }, u64 = v => { u32(v >>> 0); u32(Math.floor(v / 4294967296)); };
  u32(0x43504447); u32(2); u32(4); u32(8); u32(0); u32(0); u64(base); for (let i = 0; i < 16; i++) u32(0); u32(names.length);
  for (const e of es) { u32(e.l); out.set(e.p, q); q += e.l; u64(e.o); u64(e.s); q += 16; u32(0); out.set(files[e.n], base + e.o); }
  return out;
}
export function unzipIndex(z) { const d = new DataView(z.buffer, z.byteOffset, z.length), r = {}; let i = z.length - 22; while (d.getUint32(i, true) !== 0x06054b50) i--; let n = d.getUint16(i + 10, true), p = d.getUint32(i + 16, true); while (n--) { const cs = d.getUint32(p + 20, true), nl = d.getUint16(p + 28, true), xl = d.getUint16(p + 30, true), cl = d.getUint16(p + 32, true), lo = d.getUint32(p + 42, true), name = new TextDecoder().decode(z.subarray(p + 46, p + 46 + nl)); const s = lo + 30 + d.getUint16(lo + 26, true) + d.getUint16(lo + 28, true); r[name] = z.subarray(s, s + cs); p += 46 + nl + xl + cl; } return r; }
export async function inflate(u8) { const s = new Response(new Blob([u8]).stream().pipeThrough(new DecompressionStream('deflate-raw'))); return new Uint8Array(await s.arrayBuffer()); }
export async function engineFiles(zip) { const x = unzipIndex(zip); return { 'godot.js': await inflate(x['godot.js']), 'godot.audio.worklet.js': await inflate(x['godot.audio.worklet.js']), 'godot.audio.position.worklet.js': await inflate(x['godot.audio.position.worklet.js']), 'godot.wasm.z': x['godot.wasm'] }; }
if (typeof process !== 'undefined' && process.argv && process.argv[1] && process.argv[1].endsWith('pack.mjs')) {
  const fs = await import('fs'), path = await import('path'), D = process.argv[3], F = {};
  const walk = d => { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const p = path.join(d, e.name); if (e.isDirectory()) { if (!['tools', 'web', '.godot'].includes(p)) walk(p); } else if (/^(project\.godot|assets|data|scenes\/main|scripts|shaders)/.test(p) && !/\.(uid|import)$|shot/.test(p)) F[p] = new Uint8Array(fs.readFileSync(p)); } }; walk('.');
  if (process.env.BOT) F['tests/bot.gd'] = new Uint8Array(fs.readFileSync('tests/bot.gd'));
  fs.mkdirSync(D, { recursive: true }); { const zl = await import('zlib'); fs.writeFileSync(D + '/game.pck', zl.deflateRawSync(makePck(F), { level: 9 })); }  /* dibuka lagi oleh index.html */ const E = await engineFiles(new Uint8Array(fs.readFileSync(process.argv[2]))); for (const k in E) fs.writeFileSync(D + '/' + k, E[k]); fs.copyFileSync('web/index.html', D + '/index.html'); console.log(Object.keys(F).length, 'berkas'); let t = 0; for (const k of Object.keys(F).filter(x => /\.(gd|txt|json|godot|tscn|gdshader)$/.test(x))) { t += F[k].length; console.log(F[k].length, k); } console.log('teks', t);
}
