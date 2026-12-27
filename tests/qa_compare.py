#!/usr/bin/env python3
"""Compares the .pck of the released game with that of the QA build:   python3 tests/qa_compare.py production.pck qa.pck
Every file of the released game has to be in the QA build as well, and be the same to the last byte. Only tests may have been added.
Three files cannot be the same, and are looked into: the settings, where only the name of the save folder and the first scene may differ, and Godot's two lists of what there is, where nothing may be missing or different, only tests added."""
import hashlib, re, struct, sys

SETTINGS = {"application/config/custom_user_dir_name", "application/run/main_scene"}


class Pack:
    def __init__(self, path):
        self.f = open(path, "rb"); magic, version, a, b, c, flags, base = struct.unpack("<4sIIIIIQ", self.f.read(32)); self.engine = "%d.%d.%d" % (a, b, c)
        if magic != b"GDPC" or version not in (2, 3, 4) or flags & 1: sys.exit("%s is not a pack this script can read (format %s)" % (path, version))
        self.f.seek(struct.unpack("<Q", self.f.read(8))[0] if version > 2 else 96); self.files = {}		# since format 3 the list of files is at the end
        for _ in range(self.number()):
            name = self.f.read(self.number()).rstrip(b"\0").decode().removeprefix("res://"); offset, size = struct.unpack("<QQ", self.f.read(16)); self.f.read(20); self.files[name] = (base + offset, size)
        self.sums = {k: hashlib.sha256(self.read(k)).hexdigest() for k in self.files}
    def number(self): return struct.unpack("<I", self.f.read(4))[0]
    def read(self, name): self.f.seek(self.files[name][0]); return self.f.read(self.files[name][1])


def settings(d):
    out = {}; at = 8		# after "ECFG" and how many there are
    while at < len(d):
        n, = struct.unpack_from("<I", d, at); key = d[at + 4:at + 4 + n].decode(); at += 4 + n; m, = struct.unpack_from("<I", d, at); out[key] = d[at + 4:at + 4 + m]; at += 4 + m
    return out

def ids(d):
    out = {}; at = 4
    while at < len(d): i, n = struct.unpack_from("<qI", d, at); out[d[at + 12:at + 12 + n].decode()] = i; at += 12 + n
    return out

def classes(d): return {re.search(r'"path": "([^"]*)"', c).group(1): c for c in re.findall(r"\{.*?\}", d.decode(), re.S)}


one, two = Pack(sys.argv[1]), Pack(sys.argv[2]); a, b = one.sums, two.sums; wrong = []
new = sorted(set(b) - set(a)); differ = sorted(k for k in a if k in b and a[k] != b[k]); names = {k.split("/")[-1].split(".")[0] for k in new if k.startswith("tests/")}
is_test = lambda k: k.startswith(("tests/", "res://tests/")) or (k.startswith(".godot/exported/") and k.split("/")[-1].split("-", 2)[-1].split(".")[0] in names)		# a scene is packed under a name like export-1234-name.scn
wrong += ["missing: " + k for k in a if k not in b] + ["added, but not a test: " + k for k in new if not is_test(k)]
for k in differ:
    how = {"project.binary": settings, ".godot/uid_cache.bin": ids, ".godot/global_script_class_cache.cfg": classes}.get(k)
    if how is None: wrong.append("not the same: " + k); continue
    x, y = how(one.read(k)), how(two.read(k)); other = sorted(i for i in set(x) | set(y) if x.get(i) != y.get(i)); ok = set(other) == SETTINGS if how is settings else all(i not in x and is_test(i) for i in other)
    print("  %s: %d entries, %s" % (k, len(x), "different: " + ", ".join(other) if how is settings else "all of them the same, %d tests added" % len(other) if ok else "NOT ONLY TESTS ADDED"))
    if not ok: wrong.append("%s: %s" % (k, other[:5]))
if one.engine != two.engine: wrong.append("made with another Godot")
print("Godot %s, %d files in the released game (%.1f MB). In the QA build %d are the same to the last byte, %d differ as above, %d are missing, and %d tests were added." % (one.engine, len(a), sum(s for _, s in one.files.values()) / 1e6, len(set(a) & set(b)) - len(differ), len(differ), len(set(a) - set(b)), len(new)))
print("What the music is made of, in both:"); [print("  %s  %s" % (a[k], k)) for k in sorted(a) if re.search(r"(sun_silence|/adaptive/|(rhythm|arrangement|opera)\.wav-|core/music\.gdc|play/conductor\.gdc|data/music\.json)", k) and not k.endswith((".import", ".remap")) and a[k] == b.get(k)]
for w in wrong: print("NOT AS IT SHOULD BE:", w)
print("THE TWO BUILDS DIFFER IN MORE THAN THE TESTS." if wrong else "The QA build is the released game with the tests in it."); sys.exit(1 if wrong else 0)
