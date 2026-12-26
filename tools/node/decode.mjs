// Unpacks a compressed GLB (Draco, Meshopt, KTX2, quantised) into a plain one that any tool can read.  node decode.mjs in.glb out.glb <ktx binary>
import { NodeIO } from '@gltf-transform/core'; import { ALL_EXTENSIONS } from '@gltf-transform/extensions'; import { dequantize } from '@gltf-transform/functions';
import draco3d from 'draco3dgltf'; import { MeshoptDecoder } from 'meshoptimizer'; import { execFileSync } from 'node:child_process'; import fs from 'node:fs'; import os from 'node:os'; import path from 'node:path';
const [,, src, dst, ktx] = process.argv; await MeshoptDecoder.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({ 'draco3d.decoder': await draco3d.createDecoderModule(), 'meshopt.decoder': MeshoptDecoder });
const doc = await io.read(src); await doc.transform(dequantize({ pattern: /^(POSITION|NORMAL|TEXCOORD|TANGENT|COLOR)/ }));
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'ktx-')); let n = 0;
for (const t of doc.getRoot().listTextures()) {
  if (t.getMimeType() !== 'image/ktx2') continue;
  const a = path.join(tmp, `${n}.ktx2`), b = path.join(tmp, `${n}.png`); n++; fs.writeFileSync(a, t.getImage());
  execFileSync(ktx, ['extract', '--transcode', 'rgba8', a, b]); t.setImage(fs.readFileSync(b)).setMimeType('image/png');
}
for (const e of doc.getRoot().listExtensionsUsed()) if (/draco|meshopt|basisu|quantization/i.test(e.extensionName)) e.dispose();
await io.write(dst, doc); console.log(path.basename(dst), 'pictures', n, Math.round(fs.statSync(dst).size / 1e6) + ' MB');
