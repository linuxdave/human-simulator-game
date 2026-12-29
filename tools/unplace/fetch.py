"""Fetches everything The Unplace is made of: scanned models, photographed surfaces and one sky, all CC0, from Poly Haven and ambientCG. Nothing here is run or opened by the game.
   python3 -I tools/unplace/fetch.py <empty folder for the downloads> [--note licenses/unplace-CC0.txt] [--only name,name]
What is already there is not fetched again. Every file is checked against the maker's own MD5 where there is one, and its SHA-256 goes into the note."""
import concurrent.futures as futures, hashlib, io, json, os, re, subprocess, sys, zipfile

AGENT = 'cc0-asset-fetch/1.0'
MODELS = {  # name: size of its pictures
    # the herd
    'ArmChair_01': '2k', 'GreenChair_01': '2k', 'Sofa_01': '2k', 'Ottoman_01': '2k', 'BarberShopChair_01': '2k', 'Rockingchair_01': '1k', 'mid_century_lounge_chair': '1k',
    # the bed, the tea and the sun
    'GothicBed_01': '2k', 'tea_set_01': '2k', 'strawberry_chocolate_cake': '1k', 'croissant': '1k', 'desk_lamp_arm_01': '1k', 'Chandelier_01': '2k',
    # who is waiting, and with what
    'vintage_grandfather_clock_01': '2k', 'vintage_suitcase': '1k', 'antique_ceramic_vase_01': '1k', 'vintage_oil_lamp': '1k', 'Television_01': '1k',
    # what grows, and what lies about
    'quiver_tree_01': '2k', 'quiver_tree_02': '2k', 'jacaranda_tree': '2k', 'root_cluster_01': '2k', 'fern_02': '1k', 'crystalline_iceplant': '1k', 'cheiridopsis_succulent': '1k', 'moss_01': '1k', 'lambis_shell': '2k',
    'flower_gazania': '1k', 'anthurium_botany_01': '1k', 'namaqualand_boulder_06': '2k', 'moon_rock_05': '1k',
    # the foyer, and behind the sky
    'marble_bust_01': '2k', 'concrete_cat_statue': '1k', 'brass_candleholders': '1k', 'ornate_mirror_01': '1k', 'fancy_picture_frame_02': '1k', 'throw_pillows_01': '1k', 'wooden_ladder': '1k', 'filmstrip_projector_8mm': '1k', 'horse_statue_01': '1k',
}
SURFACES = {k: '1k' for k in ['velour_velvet', 'floral_jacquard', 'quatrefoil_jacquard_fabric', 'wool_boucle', 'curly_teddy_natural', 'crepe_satin', 'rough_linen', 'ribbed_corduroy', 'gingham_check', 'hessian_230', 'leather_white', 'coral_ground_02', 'wood_peeling_paint_weathered', 'weathered_planks', 'plywood']}
SKIES = {'table_mountain_1_puresky': '4k', 'kloofendal_48d_partly_cloudy_puresky': '4k'}
AMBIENT = ['Moss004', 'Moss002', 'Onyx005', 'Onyx009', 'Carpet003', 'Carpet011', 'Fabric048', 'Fabric083', 'Fabric084', 'Clay005', 'Candy001', 'Leather037', 'Metal007', 'Porcelain001']
OK = re.compile(r'^[A-Za-z0-9_][A-Za-z0-9_.\-]*(/[A-Za-z0-9_][A-Za-z0-9_.\-]*)*$')      # a name that stays in its own folder


def curl(url, most=400_000_000):
    if not url.startswith(('https://api.polyhaven.com/', 'https://dl.polyhaven.org/', 'https://ambientcg.com/')): raise SystemExit('not from there: ' + url)
    r = subprocess.run(['curl', '-sS', '-f', '-L', '--retry', '3', '--max-time', '400', '--max-filesize', str(most), '-A', AGENT, url], capture_output=True)
    if r.returncode: raise RuntimeError(f'{url}: {r.stderr.decode()[:200]}')
    return r.stdout


def put(folder, name, data):
    if not OK.match(name): raise RuntimeError('odd file name: ' + name)
    p = os.path.join(folder, name); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(data); return hashlib.sha256(data).hexdigest(), len(data)


def file(folder, name, d, rows):
    p = os.path.join(folder, name); data = open(p, 'rb').read() if OK.match(name) and os.path.exists(p) else None
    if data is None or hashlib.md5(data).hexdigest() != d['md5']: data = curl(d['url'])
    if hashlib.md5(data).hexdigest() != d['md5']: raise RuntimeError('not what its maker says it is: ' + d['url'])
    sha, n = put(folder, name, data); rows.append((sha, n, d['url'].split('/ph-assets/')[1]))


def poly(kind, name, size, out):
    d = json.loads(curl('https://api.polyhaven.com/files/' + name)); who = json.loads(curl('https://api.polyhaven.com/info/' + name)); folder = os.path.join(out, kind, name); rows = []
    if kind == 'models':
        g = d['gltf'][size]['gltf']; file(folder, name + '.gltf', g, rows)
        for k, q in sorted(g['include'].items()): file(folder, k, q, rows)
        for k in [k for k in d if k == 'Alpha' or k.endswith('_alpha')]: q = d[k][size]['png']; file(folder, 'textures/' + q['url'].rsplit('/', 1)[1], q, rows)          # the outlines of leaves are not in the other files
    elif kind == 'surfaces':
        for k, to in (('Diffuse', 'color'), ('nor_gl', 'normal'), ('arm', 'arm'), ('Displacement', 'height')):
            if k in d: q = d[k][size]; e = 'jpg' if 'jpg' in q else 'png'; file(folder, f'{to}.{e}', q[e], rows)
    else: file(folder, 'sky.hdr', d['hdri'][size]['hdr'], rows)
    return kind, name, ' and '.join(who.get('authors', {'Poly Haven': ''})), 'https://polyhaven.com/a/' + name, rows


def ambient(name, out):
    folder = os.path.join(out, 'surfaces', name); url = f'https://ambientcg.com/get?file={name}_1K-JPG.zip'; os.makedirs(folder, exist_ok=True); z = os.path.join(folder, 'as_fetched.zip')
    data = open(z, 'rb').read() if os.path.exists(z) else curl(url); sha, n = put(folder, 'as_fetched.zip', data)
    for i in zipfile.ZipFile(io.BytesIO(data)).infolist():
        for k, to in (('_Color.', 'color'), ('_NormalGL.', 'normal'), ('_Roughness.', 'rough'), ('_AmbientOcclusion.', 'ao'), ('_Displacement.', 'height'), ('_Metalness.', 'metal')):
            if k in i.filename and i.filename.endswith('.jpg') and i.file_size < 60_000_000: put(folder, to + '.jpg', zipfile.ZipFile(io.BytesIO(data)).read(i))
    return 'ambient', name, 'Lennart Demes (ambientCG)', 'https://ambientcg.com/a/' + name, [(sha, n, f'get?file={name}_1K-JPG.zip')]


if __name__ == '__main__':
    out = os.path.abspath(sys.argv[1]); a = sys.argv; only = a[a.index('--only') + 1].split(',') if '--only' in a else None; want = lambda n: only is None or n in only; todo = []
    for kind, what in (('models', MODELS), ('surfaces', SURFACES), ('skies', SKIES)): todo += [(poly, (kind, n, s, out)) for n, s in what.items() if want(n)]
    todo += [(ambient, (n, out)) for n in AMBIENT if want(n)]; got = []
    with futures.ThreadPoolExecutor(6) as pool:
        for f in [pool.submit(q, *b) for q, b in todo]:
            try: got.append(f.result())
            except Exception as e: print('NOT FETCHED', e)
    print(f'{len(got)} of {len(todo)} are there, {sum(r[1] for g in got for r in g[4]) / 1e6:.0f} MB')
    if '--note' in a and len(got) == len(todo):
        L = ['What The Unplace is made of: models, surfaces and a sky by Poly Haven, https://polyhaven.com , and surfaces by ambientCG, https://ambientcg.com', 'Licence: CC0 1.0 (public domain), https://creativecommons.org/publicdomain/zero/1.0/ , as stated on https://polyhaven.com/license and https://docs.ambientcg.com/license/ .',
             'Fetched on 28 December 2026 by tools/unplace/fetch.py. Below: every one, who made it, its page, and the files that were fetched, with their SHA-256 and their size in bytes.', '', 'Used here as assets/unplace. Changed: recoloured, resized, made plainer in steps for the distance, taken apart, put together with sculptures made for this game (tools/unplace), and the surfaces put together on common sheets. The sky was painted over until it was canvas. None of the fetched files is in the game as it was.', '']
        for kind, title in (('models', 'models'), ('surfaces', 'surfaces by Poly Haven'), ('skies', 'skies'), ('ambient', 'surfaces by ambientCG')):
            q = sorted((g for g in got if g[0] == kind), key=lambda g: g[1].lower()); L += [f'{len(q)} {title}', '']
            for _, n, who, page, rows in q: L += [f'{n}, by {who}', '  ' + page] + [f'  {s} {b:>10}  {u}' for s, b, u in rows] + ['']
        open(a[a.index('--note') + 1], 'w', encoding='utf-8').write('\n'.join(L))
