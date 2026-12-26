import fs from 'fs'; import { MeshoptSimplifier as S } from 'meshoptimizer'; await S.ready;
const [d, ratio, err] = [process.argv[2], +process.argv[3], +process.argv[4]]; const f = (n) => { const b = fs.readFileSync(d + '/' + n); return b.buffer.slice(b.byteOffset, b.byteOffset + b.length); };
const p = new Float32Array(f('p')), a = new Float32Array(f('a')), i = new Uint32Array(f('i')); const [o] = S.simplifyWithAttributes(i, p, 3, a, 5, [1, 1, 1, 1, 1], null, Math.floor(i.length / 3 * ratio) * 3, err, []); fs.writeFileSync(d + '/o', Buffer.from(o.buffer, o.byteOffset, o.byteLength));
