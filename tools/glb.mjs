// Menggabungkan glTF + bin + jpg menjadi satu GLB ringkas (tanpa peta yang tidak dipakai).
export function makeGlb(gltf, get, keepNormal) {
  const j = JSON.parse(JSON.stringify(gltf)); const enc = new TextEncoder();
  const chunks = []; let off = 0;
  const push = (u8) => { const s = off; chunks.push(u8); off += u8.length; const p = (4 - off % 4) % 4; if (p) { chunks.push(new Uint8Array(p)); off += p; } return s; };
  push(get(j.buffers[0].uri));
  for (const m of j.materials || []) {
    if (!keepNormal) delete m.normalTexture; delete m.occlusionTexture; delete m.emissiveTexture;
    const p = m.pbrMetallicRoughness || {}; delete p.metallicRoughnessTexture; p.metallicFactor = 0; p.roughnessFactor = 0.62;
  }
  const used = new Map(), tex = [], imgs = [], im = new Map();
  const fix = (t) => { if (!t) return; if (!used.has(t.index)) { const s = j.textures[t.index]; if (!im.has(s.source)) { const u = get(j.images[s.source].uri.split('/').pop()); j.bufferViews.push({ buffer: 0, byteOffset: push(u), byteLength: u.length }); im.set(s.source, imgs.length); imgs.push({ bufferView: j.bufferViews.length - 1, mimeType: 'image/jpeg' }); } used.set(t.index, tex.length); tex.push({ source: im.get(s.source), sampler: s.sampler }); } t.index = used.get(t.index); };
  for (const m of j.materials || []) { fix(m.pbrMetallicRoughness && m.pbrMetallicRoughness.baseColorTexture); fix(m.normalTexture); }
  j.textures = tex; j.images = imgs; j.buffers = [{ byteLength: off }];
  let js = enc.encode(JSON.stringify(j)); const pad = (4 - js.length % 4) % 4; const J = new Uint8Array(js.length + pad).fill(32); J.set(js);
  const out = new Uint8Array(28 + J.length + off), dv = new DataView(out.buffer);
  dv.setUint32(0, 0x46546c67, true); dv.setUint32(4, 2, true); dv.setUint32(8, out.length, true);
  dv.setUint32(12, J.length, true); dv.setUint32(16, 0x4e4f534a, true); out.set(J, 20);
  let p = 20 + J.length; dv.setUint32(p, off, true); dv.setUint32(p + 4, 0x004e4942, true); p += 8;
  for (const c of chunks) { out.set(c, p); p += c.length; } return out;
}
