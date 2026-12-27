import fs from 'fs'; import { makeGlb } from './glb.mjs';
const R = process.argv[2] + '/', O = 'assets/';
for (const f of fs.readdirSync(R).filter(x => x.endsWith('.gltf'))) { const n = f.replace('_1k.gltf', ''); fs.writeFileSync(O + n + '.glb', makeGlb(JSON.parse(fs.readFileSync(R + f)), x => new Uint8Array(fs.readFileSync(R + x)), n === 'wooden_cutting_board')); }
