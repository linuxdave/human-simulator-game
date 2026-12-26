// Grows trees with EZ-Tree (Daniel Greenheck, MIT) and writes their triangles as JSON for the Python packer.   node trees.mjs out.json
const el = () => ({ addEventListener() {}, removeEventListener() {}, style: {}, getContext: () => null }); globalThis.document = { createElementNS: el, createElement: el }; globalThis.window = globalThis; globalThis.self = globalThis;
const { Tree } = await import(process.env.HS_EZTREE_BUNDLE || './eztree.bundle.mjs'); import fs from 'node:fs';
const WANT = [ // name, preset, seed, height in metres, changes
  ['oak_a', 'Oak Large', 21, 11.5, {}], ['oak_b', 'Oak Medium', 7, 8.5, {}], ['oak_c', 'Oak Medium', 35, 7.2, {}], ['ash_a', 'Ash Large', 5, 12.5, {}], ['ash_b', 'Ash Medium', 12, 8.8, {}], ['aspen_a', 'Aspen Large', 3, 12.0, {}], ['aspen_b', 'Aspen Medium', 44, 8.5, {}],
  ['pine_a', 'Pine Large', 9, 15.0, {}], ['pine_b', 'Pine Medium', 17, 10.5, {}], ['pine_c', 'Pine Small', 31, 6.0, {}], ['bush_a', 'Bush 1', 4, 1.5, {}], ['bush_b', 'Bush 2', 6, 1.3, {}], ['bush_c', 'Bush 3', 8, 1.7, {}]];
const flat = (g) => ({ p: Array.from(g.attributes.position.array), n: Array.from(g.attributes.normal.array), u: Array.from(g.attributes.uv.array), i: Array.from(g.index.array) }); const out = {};
for (const [name, preset, seed, height] of WANT) {
  const t = new Tree(); t.loadPreset(preset); t.options.seed = seed; const L = [];
  for (const d of [{}, { sectionStride: 2, segmentFactor: 0.6, leafStride: 2, leafScale: 1.32 }, { sectionStride: 4, segmentFactor: 0.4, leafStride: 5, leafScale: 1.95 }, { sectionStride: 9, segmentFactor: 0.3, leafStride: 26, leafScale: 4.4 }]) { const g = t.createGeometry(d); L.push({ wood: flat(g.branches), leaf: flat(g.leaves) }); }
  out[name] = { height, leaf: t.options.leaves.type, bark: t.options.bark.type, tint: t.options.leaves.tint, lods: L }; console.log(name, preset, t.options.leaves.type, t.options.bark.type, L.map((l) => `${l.wood.i.length / 3}+${l.leaf.i.length / 3}`).join(' '));
}
fs.writeFileSync(process.argv[2], JSON.stringify(out));
