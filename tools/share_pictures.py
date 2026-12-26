# Finds pictures that are in the project more than once, keeps one of each, and lets every model point to that one. The picture on the screen does not change; the game becomes smaller.
#   python3 tools/share_pictures.py           says what it would do
#   python3 tools/share_pictures.py --do      does it
import collections, glob, hashlib, json, os, re, sys
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))


def settings(p):		# how Godot is told to import it, without the names that belong to this one file
    return re.sub(r'(?m)^(source_file|uid|path[\w.]*|dest_files|deps|metadata)=.*$', '', open(p + '.import', encoding='utf-8').read())


same = collections.defaultdict(list)
for p in sorted(glob.glob('assets/*/textures/*.*')):
    if p.endswith(('.webp', '.jpg', '.png')): same[hashlib.sha256(open(p, 'rb').read()).hexdigest() + settings(p)].append(p)
models = {g: json.load(open(g, encoding='utf-8')) for g in glob.glob('assets/*/*.gltf')}
named = ''.join(open(p, encoding='utf-8', errors='ignore').read() for d in ('scripts/**/*.gd', 'data/**/*.json', 'assets/**/*.json', 'scenes/*', 'shaders/*') for p in glob.glob(d, recursive=True) if os.path.isfile(p))
use = {}		# picture that goes -> picture that stays
for q in same.values():
    if len(q) < 2: continue
    keep = [p for p in q if re.search(r'\b' + re.escape(os.path.splitext(os.path.basename(p))[0]) + r'\b', named)]		# the game asks for these by name
    first = (keep or q)[0]
    for p in q:
        if p != first and p not in keep: use[p] = first
changed = 0
for g, j in models.items():
    text = old = open(g, encoding='utf-8').read()
    for im in j.get('images', []):
        u = im.get('uri', ''); p = os.path.normpath(os.path.join(os.path.dirname(g), u))
        if p in use: text = text.replace('"%s"' % u, '"%s"' % os.path.relpath(use[p], os.path.dirname(g)).replace(os.sep, '/'))		# only the name changes, nothing else in the file
    if text == old: continue
    changed += 1
    if '--do' in sys.argv: open(g, 'w', encoding='utf-8', newline='').write(text)
size = sum(os.path.getsize(p) for p in use)
if '--do' in sys.argv:
    for p in use: os.remove(p); os.remove(p + '.import')
print('%d pictures out of %d are copies of another one (%.1f MB), %d models change' % (len(use), sum(map(len, same.values())), size / 1e6, changed))
