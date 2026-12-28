"""Who made what: writes licenses/city-dress-CC0.txt from the notes that were taken while fetching, with everything that is used and nothing else.
python3 tools/city_dress/credit.py <ph_fetched.json> <pt_fetched.json> <acg_fetched.json> [<older ph_fetched.json> <older pt_fetched.json>]"""
import glob, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, '..', '..'); text = '\n'.join(open(f, encoding='utf8').read() for f in glob.glob(HERE + '/*.py') + glob.glob(HERE + '/*.gd') if not f.endswith('credit.py'))
load = lambda i: json.load(open(sys.argv[i])) if len(sys.argv) > i else {}
used = lambda n: re.search(r'(?<!\w)' + re.escape(n) + r'(?!\w)', text) is not None
models = {n: q for d in (load(4), load(1)) for n, q in d.items() if q.get('status') == 'ok' and used(n)}; surfaces = {n: q for d in (load(5), load(2)) for n, q in d.items() if q.get('status') == 'ok' and used(n)}; ambient = {n: q for n, q in load(3).items() if q.get('status') == 'ok' and used(n)}
def entry(n, q):
    out = ['%s, by %s' % (n, ', '.join(sorted(q['authors']))), '  ' + q['page']]
    for f in q['files']: url = f[1]; sha = f[2]; out.append('  %s  %9s  %s' % (sha, f[3] if len(f) > 3 else '', url.split('/ph-assets/')[-1]))
    return '\n'.join(out)
L = ["The streets, shops, yards, park and shore of New Nibbling: models and surfaces by Poly Haven, https://polyhaven.com, and by ambientCG, https://ambientcg.com",
 "Licence of all of them: CC0 1.0 (public domain), https://creativecommons.org/publicdomain/zero/1.0/ , as stated on https://polyhaven.com/license, on https://docs.ambientcg.com/license/ and on the page of every one of them.",
 "Fetched on 27 December 2026 from dl.polyhaven.org and ambientcg.com. Below: every one that is used, who made it as far as its page says so, its page, and the files that were fetched, with their size in bytes and their SHA-256.", "",
 "Used here as assets/city_dress. Changed: taken apart, made plainer in three steps, recoloured, joined into set pieces, and their pictures made smaller and put together as the pages of common books (tools/city_dress). None of the fetched files is in the game as it was.", "",
 "%d models by Poly Haven" % len(models), ""]
L += [entry(n, models[n]) + '\n' for n in sorted(models, key=str.lower)] + ["%d surfaces by Poly Haven" % len(surfaces), ""] + [entry(n, surfaces[n]) + '\n' for n in sorted(surfaces, key=str.lower)] + ["%d models, scans and surfaces by ambientCG (Lennart Demes)" % len(ambient), ""]
L += ['%s\n  %s\n  %s  %9s\n' % (n, ambient[n]['page'], ambient[n]['sha256'], ambient[n]['size']) for n in sorted(ambient, key=str.lower)]
open(os.path.join(ROOT, 'licenses', 'city-dress-CC0.txt'), 'w', encoding='utf8').write('\n'.join(L).rstrip() + '\n')
who = sorted({a for q in list(models.values()) + list(surfaces.values()) for a in q['authors']}, key=str.lower); print(len(models), 'models,', len(surfaces), 'surfaces,', len(ambient), 'from ambientCG; made by:', ', '.join(who))
