// far.mjs <pack folder> <pack> <smallest triangle count>
// Plainer copies of big models for further away: <name>__f1, nothing off by more than 6 cm, shown from 40 m.
// Small ornaments drop out altogether, which Godot's own levels of detail cannot do. Uses meshoptimizer (MIT).
import fs from 'node:fs'; import { MeshoptSimplifier as S } from 'meshoptimizer';
await S.ready; const [dir, pack, least = '9000'] = process.argv.slice(2); const G = `${dir}/${pack}.gltf`, B = `${dir}/${pack}.bin`;
const g = JSON.parse(fs.readFileSync(G)); if (g.nodes.some(n => /__f\d$/.test(n.name ?? ''))) { console.log('already done'); process.exit(); }
let bin = fs.readFileSync(B); const parts = [bin]; let size = bin.length; const T = { 5126: Float32Array, 5125: Uint32Array, 5123: Uint16Array, 5121: Uint8Array }, N = { SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4 };
const get = i => { const a = g.accessors[i], v = g.bufferViews[a.bufferView], n = N[a.type], C = T[a.componentType], o = (v.byteOffset ?? 0) + (a.byteOffset ?? 0); return new C(bin.buffer.slice(bin.byteOffset + o, bin.byteOffset + o + a.count * n * C.BYTES_PER_ELEMENT)); };
const put = (arr, type, target, ctype, lim) => { while (size % 4) { parts.push(Buffer.from([0])); size++; } const b = Buffer.from(arr.buffer, arr.byteOffset, arr.byteLength); g.bufferViews.push({ buffer: 0, byteOffset: size, byteLength: b.length, target }); parts.push(b); size += b.length; const a = { bufferView: g.bufferViews.length - 1, componentType: ctype, count: arr.length / N[type], type }; if (lim) { a.min = [1e9, 1e9, 1e9]; a.max = [-1e9, -1e9, -1e9]; for (let i = 0; i < arr.length; i++) { a.min[i % 3] = Math.min(a.min[i % 3], arr[i]); a.max[i % 3] = Math.max(a.max[i % 3], arr[i]); } } g.accessors.push(a); return g.accessors.length - 1; };
const roots = g.scenes[g.scene ?? 0].nodes; let made = 0;
for (const n of [...g.nodes]) {
	if (n.mesh === undefined || /__l\d$/.test(n.name)) continue; const m = g.meshes[n.mesh], tris = m.primitives.reduce((s, p) => s + g.accessors[p.indices].count / 3, 0); if (tris < +least || /interior|ivy|linde|conifer|flowers|vespa|road/.test(n.name)) continue;
	const count = [];
	for (const [l, E] of [[1, 0.06]]) {
		const prims = []; let kept = 0;
		for (const p of m.primitives) {
			const pos = get(p.attributes.POSITION), nor = get(p.attributes.NORMAL), uv = p.attributes.TEXCOORD_0 !== undefined ? get(p.attributes.TEXCOORD_0) : new Float32Array(pos.length / 3 * 2), idx = new Uint32Array(get(p.indices)), k = pos.length / 3, extra = new Float32Array(k * 5);
			for (let i = 0; i < k; i++) { extra.set(nor.subarray(i * 3, i * 3 + 3), i * 5); extra[i * 5 + 3] = uv[i * 2]; extra[i * 5 + 4] = uv[i * 2 + 1]; }
			const w = E * 0.7, t = 0.45; let low;
			if (/roof/.test(g.materials[p.material].name) && idx.length > 60000) {		// a roof of loose tiles: from afar only the broad upper faces show
				const keep = []; for (let i = 0; i < idx.length; i += 3) { const [a, b, c] = [idx[i] * 3, idx[i + 1] * 3, idx[i + 2] * 3], u = [0, 1, 2].map(q => pos[b + q] - pos[a + q]), v = [0, 1, 2].map(q => pos[c + q] - pos[a + q]), x = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]], area = Math.hypot(...x) / 2; if (x[1] / (area * 2 + 1e-9) > 0.5 && area > 0.012) keep.push(idx[i], idx[i + 1], idx[i + 2]); } low = new Uint32Array(keep);
			} else [low] = S.simplifyWithAttributes(idx, pos, 3, extra, 5, [w, w, w, t, t], null, 0, E, ['ErrorAbsolute', 'Prune']);
			if (low.length < 3) continue;
			const seen = new Map(), out = new Uint32Array(low.length); for (let i = 0; i < low.length; i++) { let q = seen.get(low[i]); if (q === undefined) { q = seen.size; seen.set(low[i], q); } out[i] = q; }
			const P = new Float32Array(seen.size * 3), Q = new Float32Array(seen.size * 3), U = new Float32Array(seen.size * 2); for (const [a, b] of seen) { P.set(pos.subarray(a * 3, a * 3 + 3), b * 3); Q.set(nor.subarray(a * 3, a * 3 + 3), b * 3); U.set(uv.subarray(a * 2, a * 2 + 2), b * 2); }
			prims.push({ attributes: { POSITION: put(P, 'VEC3', 34962, 5126, true), NORMAL: put(Q, 'VEC3', 34962, 5126), TEXCOORD_0: put(U, 'VEC2', 34962, 5126) }, indices: put(seen.size < 65536 ? new Uint16Array(out) : out, 'SCALAR', 34963, seen.size < 65536 ? 5123 : 5125), material: p.material }); kept += low.length / 3;
		}
		g.meshes.push({ name: `${m.name ?? n.name}__f${l}`, primitives: prims }); g.nodes.push({ name: `${n.name}__f${l}`, mesh: g.meshes.length - 1 }); roots.push(g.nodes.length - 1); count.push(`${kept} tris, ${prims.length} parts`);
	}
	made++; console.log(n.name, tris, m.primitives.length, '->', count.join(' | '));
}
bin = Buffer.concat(parts); g.buffers[0].byteLength = bin.length; fs.writeFileSync(G, JSON.stringify(g)); fs.writeFileSync(B, bin); console.log(made, 'models,', (bin.length / 1e6).toFixed(1), 'MB');
