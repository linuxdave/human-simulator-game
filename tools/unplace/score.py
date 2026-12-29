"""“Beginners, Please”: the music of The Unplace, assets/music/unplace/beginners_please.wav.
“Beginners, please!” is called through a theatre when it is time to go on. In The Unplace nobody has ever called it. So everybody there goes on practising, and so does this piece:
it is about a small tune that is being learned. A music box tries its beginning and stops; tries again on other ground, and gets further; then has it all. A choir learns it upside down.
Then the curtain seems to go up, and the whole orchestra plays it. Nobody was watching. Somebody who has stayed behind plays it alone and cannot quite reach the high note. And the music box begins again.

Everything is worked out from sums: no recording, no sample, no SoundFont, no generator, no melody of anybody else's.
  /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -P tools/unplace/score.py [-- --stems folder]
The dice are loaded (SEED), so it comes out the same to the last bit every time. It is a ring: every tail, echo and wobble that runs out at the end comes in again at the beginning."""
import os, sys, time, wave, zlib, hashlib
import numpy as np

SR = 48000
N = 8232000						# samples once round: 171.5 seconds, and a number that goes well into Fourier's sums (2^6 · 3 · 5^3 · 7^3)
SEED = 1983
LOUD = -19.7					# LUFS: as loud as the song that plays outside
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); OUT = os.path.join(ROOT, 'assets/music/unplace/beginners_please.wav')


# ==== THE NOTES =============================================================================================================================================
# Beats are counted from 0 to 202. Four notes, D E G A, belong to every single chord in here, on whatever root it stands: C, D, E, F, G, A or B flat. The tune begins with them,
# and the five mouths out in the milk are tuned to them (G3 for Gladys, and D4 E4 G4 A4). So the ground may move as oddly as it likes: they are never wrong.
BEATS = 202
PARTS = (('the music box', 0), ('upside down', 56), ('the curtain', 111), ('nobody came', 160), ('places', 190))
PACE = ((0, 71), (11, 70), (15, 66), (18, 72), (29, 71), (31, 67), (33, 73), (50, 72), (55, 69), (58, 75), (90, 76), (92.6, 70), (94, 68), (96, 75), (106, 75), (110.5, 68), (112, 71), (131, 71), (134, 66), (136, 71), (143, 70), (145, 63), (149, 67), (157, 66), (160, 63), (164, 66), (188, 65), (192, 67), (198, 72), (202, 71))		# beat, beats per minute

TUNE = 'E5:2 A4:1  D5:2 G4:1  B4:1 D5:1 E5:1  A5:2 G5:1  E5:2 B4:1  D5:2 A4:1  G4:1 A4:1 C5:1  B4:3'		# all of it. Falling fifths, a leap, falling fourths, and a question

# beat, beats, bass, the four voices above it, what is broken up into small notes, and what it is
GROUND = '''
  0  6  G2   | G3 B3 D4 A4     | -                    | G add9
  6  3  G2   | G3 B3 E4 A4     | -                    | G6/9
  9  3  G2   | G3 B3 D4 A4     | -                    | G add9
 12  3  E2   | G3 B3 D4 A4     | -                    | Em11
 15  3  E2   | G3 B3 D4 F#4    | -                    | Em9
 18  3  Bb2  | F3 A3 D4 E4     | -                    | Bb maj7 #11
 21  3  C3   | G3 A3 D4 E4     | -                    | C6/9
 24  3  B2   | G3 B3 D4 E4     | -                    | G6/B
 27  3  A2   | G3 B3 D4 E4     | -                    | A9sus4
 30  2  A2   | G3 B3 E4 A4     | -                    | A9sus4
 32  3  F2   | G3 A3 C4 E4     | C4 F4 G4             | F maj9
 35  3  G2   | A3 B3 D4 E4     | B3 E4 A4             | G6/9
 38  3  E2   | G3 B3 D4 F#4    | D4 B3 D4             | Em9
 41  3  C3   | G3 B3 D4 E4     | D4 E4 B4             | C maj9
 44  3  A2   | G3 A3 C4 E4     | C4 E4 G4             | Am9
 47  3  Bb2  | F3 A3 D4 E4     | A3 D4 F4             | Bb maj7 #11
 50  3  C3   | G3 A3 D4 E4     | E4 D4 E4             | C6/9
 53  3  A2   | G3 B3 D4 E4     | D4 E4 G4             | A9sus4
 56  8  D3   | F3 A3 C4 E4     | D4 F4 A4 C5 E5       | Dm9
 64  4  D3   | F3 A3 C4 D4     | D4 F4 A4 C5 E5       | Dm9
 68  4  Bb2  | F3 A3 C4 D4     | Bb3 D4 F4 A4 E5      | Bb maj9 #11
 72  4  G2   | G3 A3 B3 D4     | B3 D4 G4 A4 C#5      | G add9 #11
 76  4  E2   | G3 B3 D4 F#4    | B3 E4 G4 D5 F#5      | Em9
 80  4  C3   | G3 B3 D4 E4     | C4 E4 G4 B4 F#5      | C maj9 #11
 84  4  A2   | G3 C4 D4 E4     | C4 E4 A4 B4 D5       | Am11
 88  4  F2   | G3 A3 C4 E4     | C4 E4 G4 A4 B4       | F maj9 #11
 92  3  F2   | F3 A3 E4 G4     | A3 E4 G4 A4 B4       | F maj9 #5 #11
 95  4  G2   | F3 Bb3 D4 A4    | Bb3 D4 F4 A4 D5      | Gm9
 99  4  C3   | E3 Bb3 D4 G4    | Bb3 C4 E4 G4 D5      | C9
103  4  A2   | F3 A3 C4 G4     | A3 C4 E4 G4 C5       | F maj9/A
107  4  A2   | G3 B3 D4 A4     | A3 D4 E4 G4 B4       | A9sus4
111  3  Bb1  | F3 A3 D4 A4     | D4 F4 A4 D5 E5 A5    | Bb maj7 #11
114  3  C2   | G3 A3 D4 E4     | E4 G4 A4 D5 E5 G5    | C6/9
117  3  E2   | G3 B3 D4 F#4    | E4 G4 B4 D5 E5 F#5   | Em9
120  3  G2   | B3 D4 G4 A4     | D4 G4 B4 D5 G5 A5    | G add9
123  3  F2   | F3 A3 E4 G4     | C4 E4 G4 A4 C5 E5    | F maj9 #11
126  3  Bb1  | F3 A3 D4 G4     | D4 F4 G4 A4 D5 F5    | Bb maj7/6
129  3  A2   | E3 G3 C4 E4     | C4 E4 G4 A4 C5 E5    | Am7
132  3  E2   | A3 B3 D4 E4     | D4 E4 A4 B4 D5 E5    | E7sus4
135  3  F2   | A3 C4 E4 G4     | C4 F4 A4 C5 E5 G5    | F maj9
138  3  E2   | G3 C4 D4 G4     | C4 E4 G4 C5 D5 G5    | C add9/E
141  3  G2   | Bb3 D4 E4 A4    | D4 E4 G4 A4 D5 E5    | Gm6/9
144  4  Bb1  | F3 A3 D4 F4     | D4 F4 A4 C5 D5 F5    | Bb maj9
148  3  G2   | B3 D4 E4 A4     | D4 G4 A4 B4 D5 E5    | G6/9
151  3  E2   | G3 B3 D4 G4     | D4 E4 G4 B4 D5 G5    | Em7
154  3  F2   | F3 A3 C4 D4     | C4 D4 F4 A4 C5 D5    | F6
157  3  A2   | G3 A3 D4 E4     | D4 E4 G4 A4 D5 E5    | A7sus4
160  5  A2   | E3 A3 B3 E4     | -                    | A sus2
165  5  A2   | E3 G3 D4 E4     | -                    | A7sus4
170  5  F2   | F3 A3 D4 E4     | -                    | F maj7/6 #11
175  5  C3   | E3 G3 D4 E4     | -                    | C maj9
180  5  E2   | E3 G3 D4 F#4    | -                    | Em9
185  5  G2   | D3 Bb3 D4 E4    | -                    | Gm6/9
190  3  Bb2  | F3 A3 D4 E4     | D4 F4 A4 D5 E5       | Bb maj7 #11
193  3  C3   | G3 A3 D4 E4     | E4 G4 A4 D5 E5       | C6/9
196  3  D3   | G3 A3 C4 E4     | D4 G4 A4 C5 E5       | D9sus4
199  3  D3   | G3 A3 C4 D4     | D4 G4 A4 C5 D5       | D9sus4
'''

# The choir. It sings the tune in a mirror: where that falls a fifth, this rises one. After the colon: beats, and from which vowel to which
CHOIR = (
	(64, 'A4:2:oo-oh E5:2:ah-oh  D5:3:oh-oo E5:1:oo-ah  B4:2:oo-oh C#5:2:ee-ah  D5:3:ah-oo B4:1:oh-oo  G4:2:oo-oh D5:2:ah-oh  C5:3:oh-oo D5:1:oo-ah  A4:2:oo-oh B4:2:ah-oh  C#5:3:oh-mm  A4:2:oo-oh D5:2:ah-oh  E5:3:ah-oh D5:1:oh-oo  C5:1:oo-oh E5:1:oh-ah G5:2:ah-ah  E5:4:oh-ah'),
	(64, 'F4:4:oo-oh  F4:4:oh-oo  D4:4:oo-ah  F#4:4:ah-oo  E4:4:oo-oh  E4:4:oh-oo  E4:7:oo-mm  F4:4:oo-oh  E4:4:oh-ah  E4:4:oo-ah  G4:4:oh-ah'),
	(64, 'C4:4:oo-oo  A3:4:oh-oo  B3:4:oo-oh  B3:4:oh-oo  B3:4:oo-oh  C4:4:oh-oo  A3:7:oo-mm  Bb3:4:oo-oh  Bb3:4:oh-oh  C4:4:oo-oh  B3:4:oh-ah'),
	(111, 'D5:3:ah-oh  E5:3:oh-ah  D5:3:ah-ah  D5:3:ah-oh  A4:3:oh-oo  G4:3:oo-oh  E4:3:oh-oo  D4:3:oo-mm  C5:3:oo-ah  E5:3:ah-ah  D5:3:ah-ah  F5:4:ah-ah  D5:3:ah-oh  B4:3:oh-oo  A4:3:oo-oo  A4:3:oo-mm'),
	(111, 'A4:3:ah-oh  G4:3:oh-ah  B4:3:ah-ah  B4:3:ah-oh  E4:3:oh-oo  D4:3:oo-oh  C4:3:oh-oo  B3:3:oo-mm  A4:3:oo-ah  G4:3:ah-ah  A4:3:ah-ah  A4:4:ah-ah  B4:3:ah-oh  G4:3:oh-oo  F4:3:oo-oo  E4:3:oo-mm'),
	(175, 'B4:5:mm-oo  F#4:5:oo-mm'), (175, 'G4:5:mm-oo  D4:5:oo-mm'), (175, 'D4:5:mm-oo  B3:5:oo-mm'),
	(193, 'E4:3:mm-oo  E4:3:oo-oo  D4:3:oo-mm'), (193, 'D4:3:mm-oo  C4:3:oo-oo  C4:3:oo-mm'))
GOOEY = { 18: .30, 68: .24, 72: .24, 111: .30, 126: .26, 144: .34, 148: .40, 185: .30, 190: .30, 0: .34 }		# at these beats the slow keyboard takes its time to slide from one chord into the next
TOO_EARLY = ((30.15, 'E4', 'A4', 1.05),)		# one of them comes in where nobody does, and stops
# Somebody very low, who sings the way down. It is a staircase that changes from flats to sharps halfway, and one does not notice where
DOHM = (64, 'D3:1.5 D3:.5 D3:1.5 C3:.5  Bb2:1.5 F3:.5 Bb2:1.5 A2:.5  G2:1.5 G2:.5 G2:1.5 F#2:.5  E2:1.5 B2:.5 E2:1.5 D3:.5  C3:1.5 C3:.5 C3:1.5 B2:.5  A2:1.5 E3:.5 A2:1.5 G2:.5  F2:1.5 F2:.5 F2:2  F2:2 -:1  G2:1.5 D3:.5 G2:1.5 A2:.5  C3:1.5 C3:.5 C3:1.5 B2:.5  A2:1.5 A2:.5 A2:1.5 G2:.5  A2:1.5 E3:.5 A2:2')

# What the music box plays: (beat, notes, how hard)
BOX = (
	(6, 'E5:2 A4:1  D5:2 G4:1  B4:3', .80),				# the first time it gets no further than this
	(18, 'E5:2 A4:1  D5:2 G4:1  B4:1 D5:1 E5:1  A5:3', .88), (30.5, 'A4:.5 E5:1', .30),
	(32, TUNE, .92),
	(67, 'E6:.5 A5:.5', .42), (75, 'B5:.5 E5:.5', .40), (79, 'E6:.5 B5:.5', .36), (83, 'D6:.5 G5:.5', .42), (87, 'E6:.5 A5:.5', .38),		# the mirror's answer
	(88, 'E5:1.5 A4:.5  D5:1.5 G4:.5  B4:1', .62),		# it tries to join in, and does not get far
	(111, 'E6:3  D6:3  B5:3  A6:3  E6:3  D6:3', .34), (135, 'A5:2 D5:1  G5:2 C5:1  E6:3  D6:4  E6:3  D6:3', .36),
	(176, 'A4:1.5 E5:2.5', .50), (186.5, 'E5:1.5 A4:2', .34),		# from far away
	(193.4, 'E5:1', .40), (196.2, 'E5:1.8 A4:1', .46))
BENT = { 'G4': -17, 'B4': -11, 'D5': 5, 'E5': -4, 'A5': 9, 'C5': 7, 'A4': 3, 'G5': -8 }		# hundredths of a semitone: it is not a new music box

REED = ((32, 'A3:1.5 C4:1.5  B3:1.5 D4:1.5  G4:2 F#4:1  E4:2 D4:1  C4:1.5 E4:1.5  D4:1.5 F4:1.5  E4:1.5 C4:1.5  D4:3', .8), (199, 'G4:1 A4:1 C5:1 B4:4.5', 1.0))		# a hollow one, under the tune. And at the very end it finds how the tune should have ended all along: over the edge, on the first chord of the beginning
BRASS = '''
107  4  .30  A2 E3 A3
111  3  .62  Bb2 F3 D4
114  3  .60  C3 G3 E4
117  3  .66  E3 B3 E4
120  3  .74  G2 D3 D4
123  3  .58  F2 C3 A3
126  3  .50  Bb2 F3 D4
129  3  .42  A2 E3 C4
132  3  .30  E2 B2 D4
135  3  .66  F2 C3 A3 C4
138  3  .72  E3 G3 C4
141  3  .86  G2 D3 Bb3 D4
144  4  1.0  Bb2 F3 A3 D4
148  3  .72  G2 D3 B3
151  3  .52  E3 B3
154  3  .38  F2 C3
157  3  .24  A2 E3
'''
HORN = ((123, 'C4:2 B3:1  A3:2 G3:1  E4:1 G4:1 A4:1  B3:3', .5), (148, 'E4:2 A3:1  D4:2 G3:1  A3:3', .72))		# one of them has a line of its own. The second time it is the tune, under the end of the tune
DRUM = ((111, 'Bb2', .8), (114, 'C3', .35), (117, 'E3', .35), (120, 'G2', .7), (126, 'Bb2', .35), (135, 'F2', .6), (138, 'E3', .3), (144, 'Bb2', 1.0), (146, 'F2', .4), (148, 'G2', .55), (157, 'A2', .25))
ROLLS = ((108.5, 111, 'A2', .34), (141.5, 144, 'F2', .55))

# Whoever stayed behind: beat, note, how loud from there on, and how long it takes to slide there. It is after the A in bar three, and only just does not get it
ALONE = ((159.2, 'E5', .55, .1), (162.4, 'A4', .8, .55), (165.1, 'D5', .85, .32), (167.5, 'G4', .75, .6), (170.0, 'B4', .8, .22), (171.05, 'D5', .9, .2), (172.0, 'E5', 1.0, .2), (173.1, 'A5', 1.0, .85), (174.6, 'G5', .7, .9), (175.6, 'E5', 0, .8),
	(180.1, 'E5', .75, .2), (182.6, 'B4', .8, .5), (185.1, 'D5', .8, .3), (187.6, 'A4', .7, .7), (189.9, 'G4', .42, 1.3), (191.4, 'D4', 0, 2.2))
MISSED = (173.1, 174.7, -34)		# from beat, to beat, and by so many hundredths of a semitone

# The desk: how loud each of them is where they play (LUFS, before everything is made as loud as LOUD), how much goes into the hall, how much onto the echo tape, and how far their own tape wobbles (cents, slowly and fast)
DESK = {
	'box': (-26.5, .46, .16, 3, .8), 'comb': (-32.0, .50, .10, 3, .8), 'reed': (-30.0, .42, .10, 4, .8), 'machine': (-25.5, .32, .0, 8, 1.4), 'warm': (-26.0, .20, .0, 6, 1.0), 'choir': (-26.0, .58, .06, 5, 1.0), 'dohm': (-26.5, .24, .05, 4, .8), 'dots': (-23.5, .22, .34, 8, 1.6),
	'bass': (-22.5, .05, .0, 2, .4), 'brass': (-24.0, .40, .0, 4, .8), 'fiddles': (-22.0, .40, .06, 5, 1.0), 'harp': (-29.5, .46, .10, 3, .8), 'alone': (-25.5, .58, .30, 6, 1.0), 'drum': (-28.5, .46, .0, 2, .3), 'glass': (-30.5, .58, .0, 6, .8), 'odds': (-35.0, .52, .12, 4, 1.0) }
# and who is pulled up or down when (beat, decibels)
FADERS = {
	'machine': ((0, -3.5), (15, -3), (19, -2.5), (32, -3), (50, -2.5), (57, -7), (66, -11), (88, -12), (95, -8), (108, -2), (112, -1), (134, -1.5), (144, 1), (150, -1), (158, -6), (163, -19), (188, -19), (193, -8), (199, -3.5), (202, -3.5)),
	'warm': ((0, -5), (32, -4), (55, -4), (58, -3.5), (92, -4), (108, -1), (112, -1), (144, 0), (158, -4), (164, -9), (188, -8), (200, -5), (202, -5)),
	'choir': ((0, 0), (92, 0), (111, 1.5), (135, 1.5), (144, 3), (158, 0), (202, 0)) }


# ==== WHAT ONE NEEDS =========================================================================================================================================
STEP = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
def key(s): return STEP[s[0]] + {'#': 1, 'b': -1}.get(s[1], 0) + 12 * (int(s[-1]) + 1)		# 'Bb2' -> 46
def hz(m): return 440.0 * 2 ** ((np.asarray(m, float) - 69) / 12)
def dice(who): return np.random.default_rng([SEED, zlib.crc32(who.encode())])		# everybody has their own, so that changing one of them does not change the others
def line(at, text): 			# 'E5:2 A4:1' from beat at on -> (beat, beats, key, whatever else is said about it)
	out = []
	for w in text.split():
		w = w.split(':')
		if w[0] != '-': out.append((at, float(w[1]), key(w[0]), w[2:]))
		at += float(w[1])
	return out
def ground():					# -> (beat, beats, bass, the four voices, the small notes, its name)
	for l in GROUND.strip().split('\n'): a, four, small, name = l.split('|'); b, long, bass = a.split(); yield float(b), float(long), key(bass), [key(v) for v in four.split()], [key(v) for v in small.replace('-', '').split()], name.strip()

_beats = np.linspace(0, BEATS, BEATS * 200 + 1); _pace = np.interp(_beats, *zip(*PACE)); _clock = np.concatenate([[0], np.cumsum(60 / ((_pace[1:] + _pace[:-1]) / 2)) * (BEATS / (len(_beats) - 1))]); STRETCH = N / SR / _clock[-1]; _clock *= STRETCH
def sec(beat): return np.interp(beat % BEATS, _beats, _clock) + beat // BEATS * N / SR			# when a beat is. It breathes

def span(s): return max(int(s * SR), 8)
def ramp(n): return np.sin(np.linspace(0, np.pi / 2, n)) ** 2
def gate(n, up, down):			# comes up softly, stays, goes down softly
	e = np.ones(n); u = min(span(up), n // 2); d = min(span(down), n - u); e[:u] *= ramp(u); e[n - d:] *= ramp(d)[::-1]; return e
def drift(n, r, cents, rate):	# nobody holds a note quite still
	k = int(n / SR * rate) + 4; p = np.convolve(r.standard_normal(k + 2), (.25, .5, .25), 'same')[1:-1] * cents * 1.6; return np.interp(np.arange(n) * (rate / SR) + r.random(), np.arange(k), p)
def cents(c): return 2 ** (np.asarray(c) / 1200)
def turns(f, r=None): return np.cumsum(f) / SR + (r.random() if r is not None else 0)

_tables = {}
def table(name, make):			# one wave, out of as many sines as it takes: nothing in it that is higher than it should be
	if name not in _tables:
		a = make(); s = np.zeros(4097, complex); s[1:len(a) + 1] = -.5j * a[:4096] * 8192; t = np.fft.irfft(s, 8192); _tables[name] = np.append(t, t[0]).astype(np.float32)
	return _tables[name]
def read(t, turn): x = (turn % 1.0) * 8192; i = x.astype(np.int32); return t[i] + (x - i).astype(np.float32) * (t[i + 1] - t[i])
def upto(f, top=13000): return np.arange(1, max(int(top / f), 1) + 1)
def closing(f, c, peak=0.0): return (1 + (f / c) ** 2) ** -1.5 * (1 + peak * np.exp(-(np.log2(f / c) / .28) ** 2))		# a low-pass with a soft shoulder

DOORS = 2 ** np.arange(6.5, 13.7, .5)
def swept(f0, turn, cut, shape, peak=0.0, tag=''):		# a filter that moves: there is a row of waves that have been through it already, and one walks along between them
	k = upto(f0); at = np.clip(np.log2(np.maximum(cut, 1.0)) * 2 - 13, 0, len(DOORS) - 1.001); j = at.astype(int); r = (at - j).astype(np.float32); y = np.zeros(len(turn), np.float32)
	for i in range(int(j.min()), int(j.max()) + 2):
		w = np.where(j == i, 1 - r, np.where(j == i - 1, r, 0)); m = w > 0
		if m.any(): y[m] += read(table((tag, round(float(f0), 3), i, peak), lambda: shape(k) * closing(k * f0, DOORS[i], peak)), turn[m]) * w[m]
	return y
def saw(k): return 1.0 / k
def square(k): return (k % 2) / k + .12 * (1 - k % 2) / k


class Reel:						# a loop of tape for one player
	def __init__(s): s.x = np.zeros((2, N), np.float32)
	def lay(s, x, at, pan=0.0, gain=1.0):
		x = np.asarray(x, np.float32); a = (pan + 1) * np.pi / 4; x = np.stack([x * np.cos(a), x * np.sin(a)]) if x.ndim == 1 else x; i = int(round(at * SR)) % N; done = 0
		while done < x.shape[1]: m = min(N - i, x.shape[1] - done); s.x[:, i:i + m] += x[:, done:done + m] * gain; done += m; i = 0


# ==== THE PLAYERS ============================================================================================================================================
def box_note(m, hard, r, bent=0.0, long=1.0):		# a steel tooth, or what somebody with two sine waves thinks one sounds like
	f = float(hz(m)) * cents(bent); tail = 2.3 * (660 / f) ** .55 * long; n = span(min(tail * 3.2, 7)); t = np.arange(n) / SR; w = 2 * np.pi * f * t; q = r.uniform(0, 6.28, 6)
	y = np.sin(w + (.25 + .75 * hard) * np.exp(-t / .30) * np.sin(2.0 * w + q[0])) * np.exp(-t / tail)
	y += (.13 + .22 * hard) * np.sin(5.93 * w + .9 * np.exp(-t / .05) * np.sin(8.71 * w)) * np.exp(-t / .17) + .10 * np.sin(3.007 * w + q[1]) * np.exp(-t / (tail * .28)) + .08 * hard * np.sin(12.3 * w + q[2]) * np.exp(-t / .04)
	up = np.minimum(t / .0022, 1) ** 2 * np.minimum((n - np.arange(n)) / 2400, 1); side = [.22 * np.sin(w * cents(c) + p) * np.exp(-t / (tail * .8)) for c, p in ((2.1, q[3]), (-1.7, q[4]))]
	return np.stack([y + side[0], y + side[1]]) * up * hard ** 1.2

def play_box():
	r = dice('box'); reel = Reel(); names = {key(k): v for k, v in BENT.items()}
	for start, text, hard in BOX:
		for i, (b, long, m, _) in enumerate(line(start, text)):
			late = {6: (0, .02, .05, .10, .20)}.get(start, (0,) * 40)[i]			# the first time the spring runs down
			v = hard * (1.0 if long >= 2 else .80) * r.uniform(.90, 1.06); reel.lay(box_note(m, min(v, 1.05), r, names.get(m, 0)), sec(b + late) + r.normal(0, .007), np.clip((m - 74) * .03 + r.normal(0, .06), -.5, .5))
	return reel
def play_comb():				# the lower teeth of the same box, between the notes of the tune
	r = dice('comb'); reel = Reel()
	for b, long, _, _, small, _ in ground():
		if 32 <= b < 56:
			walk = b in (38, 50); times = (.5, 1.5, 2.5) if walk else (.5, 1.0, 1.5)
			for i, m in enumerate(small): reel.lay(box_note(m, (.52, .44, .48)[i] * r.uniform(.85, 1.1), r, r.normal(-4, 5), .8), sec(b + times[i]) + r.normal(0, .011), -.25 + .1 * i)
		if b == 53: reel.lay(box_note(key('G4'), .34, r, -17), sec(b + 2.05), .1)
	return reel

def play_reed():
	r = dice('reed'); reel = Reel()
	for start, text, hard in REED:
		last = None; notes = line(start, text)
		for b, long, m, _ in notes:
			t0 = sec(b) - .03; n = span(sec(b + long) - t0 + (.10 if b < start + sum(q[1] for q in notes[:-1]) else .9)); t = np.arange(n) / SR; f = float(hz(m)); push = hard * np.interp(t / (n / SR), (0, .35, .8, 1), (.7, 1, .85, .5)); wob = 9 * np.clip((t - .3) / .6, 0, 1) * np.sin(2 * np.pi * 4.6 * t + r.uniform(0, 6))
			y = swept(f, turns(f * cents((np.clip(last - m, -5, 5) * 100 * np.exp(-t / .03) if last else 0) + wob + drift(n, r, 4, 1.2)), r), 420 + 1150 * push ** 1.5, square, .3, 'sq') + .012 * r.standard_normal(n); reel.lay(y * push * gate(n, .06, .11 if n < span(3) else 1.2), t0, .22); last = m
	return reel

def voices(slot, first=0, last=BEATS):		# one voice of the chords, with whatever stays the same held over
	out = []
	for b, long, _, four, _, _ in ground():
		if first <= b < last:
			if out and out[-1][2] == four[slot] and abs(out[-1][0] + out[-1][1] - b) < 1e-6: out[-1][1] += long
			else: out.append([b, long, four[slot]])
	return out
def play_machine():				# the string machine: every note there is, thin and all in step, and then through three wobbling lines at once
	r = dice('machine'); reel = Reel()
	def tooth(f): k = upto(f, 14000); h = k * f; return 1 / k / np.sqrt(1 + (420 / h) ** 2) / (1 + (h / 5200) ** 2)
	for slot in range(4):
		for b, long, m in voices(slot):
			t0 = sec(b) - .05 + r.uniform(0, .05); n = span(sec(b + long) - t0 + 1.25); f = float(hz(m)); turn = turns(f * cents(drift(n, r, 1.5, .7)), r); up = r.uniform(.42, .7)
			stops = np.interp(b, (0, 56, 95, 111, 135, 144, 148, 160, 202), (.55, .5, .6, .8, 1.1, 1.3, .9, .5, .55))
			y = read(table(('m', m), lambda: tooth(f)), turn) + stops * read(table(('m', m + 12), lambda: tooth(2 * f)), turn * 2) + (.25 * stops * read(table(('m', m + 24), lambda: tooth(4 * f)), turn * 4) if slot > 1 else 0)
			reel.lay(y * gate(n, up, 1.35) * (.85, .9, .95, 1.05)[slot], t0, 0)
	return reel
def play_warm():				# a slow analogue keyboard: three oscillators to a key that cannot agree, and a filter that opens as if it were thinking
	r = dice('warm'); reel = Reel()
	for slot in range(4):
		last = None
		for b, long, m in voices(slot):
			t0 = sec(b) - .06 + r.uniform(0, .07); n = span(sec(b + long) - t0 + 1.6); x = np.linspace(0, 1, n); f = float(hz(m)); slide = np.clip((last or m) - m, -4, 4) * 100 * np.exp(-np.maximum(np.arange(n) / SR - .06, 0) / GOOEY.get(b, .13)); last = m; open_ = 480 + 1150 * np.sin(np.pi * np.minimum(x * 1.15, 1)) ** 1.5 * r.uniform(.8, 1.15); y = np.zeros((2, n), np.float32)
			for c, p in ((-7.5, -.75), (.6, 0), (6.9, .75)): s = swept(f, turns(f * cents(c + slide + drift(n, r, 2.6, .5)), r), open_, saw, .25, 'saw'); a = (p + 1) * np.pi / 4; y += np.stack([s * np.cos(a), s * np.sin(a)])
			reel.lay(y * gate(n, r.uniform(.7, 1.1), 1.7) * (1.0, .9, .9, .75)[slot], t0)
	return reel

# where a mouth hums: (how high, how wide, how loud) for each vowel
MOUTHS = { 'oo': ((315, 80, 1), (690, 90, .26), (2450, 160, .03), (3300, 200, .02)), 'oh': ((430, 85, 1), (780, 95, .45), (2500, 160, .07), (3350, 200, .045)), 'ah': ((710, 110, 1), (1130, 120, .60), (2620, 170, .17), (3500, 220, .11)),
	'ee': ((290, 70, 1), (2150, 150, .22), (2900, 180, .18), (3600, 220, .08)), 'mm': ((235, 70, 1), (950, 200, .04), (2150, 250, .012)) }
def mouth(f, vowel, size=1.0): return sum(a / (1 + ((f / size - c) / w) ** 2) ** .75 for c, w, a in MOUTHS[vowel])
def sing(m, long, way, r, size=1.0, slide=0.0, shake=1.0, breath=.05):		# one of them: from one vowel to another, with a little of the note before in it
	n = span(long); t = np.arange(n) / SR; f = float(hz(m)); bend = drift(n, r, 5, 1.6) + r.normal(0, 5) + slide * 100 * np.exp(-t / r.uniform(.05, .11)); wob = shake * r.uniform(11, 20) * np.minimum(np.maximum(t - .25, 0) / .9, 1) * np.sin(2 * np.pi * np.cumsum(r.uniform(4.7, 5.7) * (1 + .05 * drift(n, r, 1, 2))) / SR + r.uniform(0, 6))
	turn = turns(f * cents(bend + wob), r); y = np.zeros(n, np.float32); k = upto(f, 7000); a, z = way.split('-'); x = np.clip((t / long - .10) / .55, 0, 1); x = x * x * (3 - 2 * x)
	for v, w in ((a, 1 - x), (z, x)):
		def shape(): h = mouth(k * f, v, size) * k ** -.75; return h / np.sqrt((h * h).sum())
		y += read(table(('v', round(f, 2), v, round(size, 3)), shape), turn) * w * { 'oo': .95, 'oh': 1, 'ah': 1.05, 'ee': .62, 'mm': .7 }[v]
	if breath: h = np.fft.rfftfreq(n, 1 / SR); air = np.fft.irfft(np.fft.rfft(r.standard_normal(n)) * mouth(h, z, size) * h / (h + 500), n); y += air * breath / air.std()
	return y
def play_choir():
	r = dice('choir'); reel = Reel()
	for part, (start, text) in enumerate(CHOIR):
		last = None; far = start == 175
		for b, long, m, (way,) in line(start, text):
			for i in range(4 if m > 60 else 3):
				t0 = sec(b) + r.uniform(-.03, .06); dur = sec(b + long) - t0 + r.uniform(.12, .4); slide = np.clip((last or m - .5) - m, -5, 5) * .8 if i < 2 else -.4; y = sing(m, dur, way, r, 1 + r.uniform(-.05, .07) + (.05 if m > 69 else 0), slide)
				reel.lay(y * gate(len(y), r.uniform(.16, .34) * (2 if far else 1), .42), t0, np.clip(r.normal(0, .5), -.85, .85), (1.0 if text is CHOIR[0][1] else .72) * (.55 if far else 1) * (.62 if start == 193 else 1))
			last = m
	for b, a, z, long in TOO_EARLY:
		n = span(sec(b + long) - sec(b)); t = np.arange(n) / SR; m = key(z); y = sing(m, n / SR, 'oo-ah', r, .93, key(a) - m, .5); reel.lay(y * gate(n, .05, .10), sec(b), .35, .95)
	return reel
def play_dohm():				# the bass of the choir, who is proud of it
	r = dice('dohm'); reel = Reel()
	for b, long, m, _ in line(*DOHM):
		n = span((sec(b + long) - sec(b)) * .94); t = np.arange(n) / SR; f = float(hz(m)); turn = turns(f * cents(-160 * np.exp(-t / .035) + drift(n, r, 6, 2)), r); k = upto(f, 4000); x = np.clip(t / (n / SR) * 1.5 - .25, 0, 1); y = np.zeros(n, np.float32)
		for v, w in (('oh', 1 - x), ('mm', x)): y += read(table(('d', m, v), lambda: (lambda h: h / np.sqrt((h * h).sum()))(mouth(k * f, v, .86) * k ** -.45)), turn) * w * (1 if v == 'oh' else .8)
		reel.lay(y * gate(n, .022, .16) * np.exp(-t / 1.6), sec(b) + r.normal(.004, .008), -.08, (1.0 if long > 1 else .62) * r.uniform(.92, 1.05))
	return reel

def play_dots():				# small notes, one after the other. Seven steps to the pattern, five to the accents, nine to the holes, and the ear goes looking for the bar
	r = dice('dots'); reel = Reel(); order = (0, 2, 4, 3, 1, 3, 2); loud = (1.0, .56, .78, .50, .68); count = 0
	for b, long, _, _, small, _ in ground():
		if not (56 <= b < 111 or b >= 190): continue
		for s in range(int(long * 4)):
			at = b + s / 4; count += 1; back = b >= 190
			if count % 9 == 4 or (92.9 < at < 94.6 and s % 2) or at > 94.6 and b == 92 or (back and (count % 9 in (1, 6, 7) or at > 200)): continue
			m = small[order[count % 7]] + (12 if count % 11 == 7 and small[order[count % 7]] < 74 else 0); hard = loud[count % 5] * r.uniform(.88, 1.1); f = float(hz(m)); n = span(.95); t = np.arange(n) / SR
			lift = np.interp(at, (56, 62, 76, 88, 92, 95, 108, 111, 190, 202), (.55, .8, 1.15, 1.5, .8, 1.0, 2.1, 1.6, .9, .45)); cut = 300 + 3300 * lift * hard * np.exp(-t / .13); turn = turns(f * cents(7 * np.sin(2 * np.pi * 4.7 * (t + sec(at))) + r.normal(0, 4) - 14 * np.exp(-t / .02)), r)
			y = (swept(f, turn, cut, square, 1.6, 'sq') + .4 * swept(f, turn + .003 * np.sin(2 * np.pi * .7 * t), cut * .8, saw, .3, 'saw')) * np.exp(-t / .27) * gate(n, .005, .3); late = (.036 if s % 2 else 0) + .02 * np.sin(2 * np.pi * count / 7)
			reel.lay(y, sec(at + late) + r.normal(0, .005), .34 * np.sin(count * 2 * np.pi / 7 * 2), hard * np.interp(at, (56, 60, 107, 111, 190, 192, 200), (.35, 1, 1, .7, .5, .55, .2)))
	return reel
def play_bass():
	r = dice('bass'); reel = Reel(); notes = []
	for b, long, m, _, _, _ in ground():
		if DOHM[0] <= b < 111: continue			# there it plays what is sung
		if notes and notes[-1][2] == m and b not in (56, 160): notes[-1][1] += long
		else: notes.append([b, long, m])
	notes += [[b, long, m] for b, long, m, _ in line(*DOHM)]
	for b, long, m in notes:
		t0 = sec(b) - .01; n = span(sec(b + long) - t0 + (.35 if long > 2 else .06)); t = np.arange(n) / SR; f = float(hz(m)); turn = turns(f * cents(drift(n, r, 3, .8)), r); y = read(table(('b', m), lambda: np.array([1, .42, .22, .10, .06, .03])), turn)
		if f < 70: y += .8 * read(table('b+', lambda: np.array([1, .3, .12])), turn * 2)		# small loudspeakers know nothing of the lowest octave
		reel.lay(y * gate(n, .05 if 56 <= b < 111 else .22, .45 if long > 2 else .14) * (.72 + .28 * np.exp(-t / .9)), t0, 0, np.interp(b, (0, 12, 32, 56, 64, 107, 111, 144, 157, 160, 190, 202), (.6, .7, .8, .5, .62, .8, 1, 1.1, .7, .42, .5, .6)))
	return reel

def play_brass():				# low, round, and made of nothing but filter
	r = dice('brass'); reel = Reel()
	def blow(m, b, long, hard, pan, peak=.55):
		t0 = sec(b) - .04 + r.uniform(0, .05); n = span(sec(b + long) - t0 + .38); t = np.arange(n) / SR; x = t / (n / SR); f = float(hz(m)); push = np.interp(x, (0, .12, peak, .86, 1), (.25, .62, 1, .62, .2)); push = push * hard; y = np.zeros((2, n), np.float32)
		for c, p in ((-5, -.35), (4.5, .35)):
			turn = turns(f * cents(c - 38 * np.exp(-t / .07) + drift(n, r, 3, 1) + 7 * np.clip(t - .7, 0, 1) * np.sin(2 * np.pi * 4.9 * t + r.uniform(0, 6))), r); s = swept(f, turn, 170 + 1250 * push ** 1.5 * (f / 175) ** .3, saw, .35, 'saw'); a = (np.clip(pan + p, -1, 1) + 1) * np.pi / 4; y += np.stack([s * np.cos(a), s * np.sin(a)])
		reel.lay(y * gate(n, .16, .42) * push ** .8, t0)
	for l in BRASS.strip().split('\n'):
		w = l.split()
		for i, v in enumerate(w[3:]): blow(key(v), float(w[0]), float(w[1]), float(w[2]) * (1, .8, .75, .75)[i], (-.1, .3, -.35, .1)[i])
	for start, text, hard in HORN:
		for b, long, m, _ in line(start, text): blow(m, b, long, hard * 1.05, -.45, .4)
	return reel
def play_fiddles():				# all the strings there are, on the tune: once where it belongs, and once a fourth higher
	r = dice('fiddles'); reel = Reel(); last = None; all_ = line(111, TUNE) + [(135 + b + (1 if b > 11 else .5 if b == 11 else 0), long + (.5 if b in (9, 11) else 0), m + 5, x) for b, long, m, x in line(0, TUNE)]		# the highest bar is a beat longer than the others
	for b, long, m, _ in all_:
		for up, gain in ((0, 1.0), (-12, .72)) + (((12, .16),) if 135 <= b < 148 else ()):
			t0 = sec(b) - .05; n = span(sec(b + long) - t0 + .22); t = np.arange(n) / SR; f = float(hz(m + up)); hard = np.interp(b, (111, 120, 129, 132, 135, 144, 147, 157, 160), (.66, .86, .68, .5, .74, 1, .92, .58, .3)); x = t / (n / SR); push = hard * np.interp(x, (0, .3, .75, 1), (.72, 1, .9, .6)); y = np.zeros((2, n), np.float32)
			for i in range(5):
				slide = (np.clip(last - m, -9, 9) * 100 * np.exp(-np.maximum(t - .02 * r.random(), 0) / .042)) if last else 0; wob = 13 * np.clip((t - .18) / .5, 0, 1) * np.sin(2 * np.pi * r.uniform(5.0, 5.9) * t + r.uniform(0, 6)); c = (i - 2) * 5.5 + r.normal(0, 1.5)
				s = swept(f, turns(f * cents(c + slide + wob + drift(n, r, 3, 1.3)), r), 700 + 2600 * push ** 1.4, saw, .1, 'saw'); a = ((i - 2) * .42 + 1) * np.pi / 4; y += np.stack([s * np.cos(a), s * np.sin(a)])
			reel.lay(y * gate(n, .11, .24) * push, t0, 0, gain)
		last = m
	return reel
def play_harp():
	r = dice('harp'); reel = Reel(); up = (0, 1, 2, 3, 4, 5, 4, 3, 2, 1, 2, 3); long_ = up + (4, 5, 4, 2)
	for b, long, _, _, small, _ in ground():
		if len(small) != 6: continue
		for i, j in enumerate((long_ if long == 4 else up)):
			at = b + i / 4; m = small[j]; f = float(hz(m)); n = span(2.4); t = np.arange(n) / SR; hard = np.interp(at, (111, 120, 131, 134, 144, 150, 159), (.55, .8, .6, .4, 1, .7, .15)) * (1 if i % 4 == 0 else .7) * r.uniform(.8, 1.1); y = np.zeros(n)
			for k in range(1, min(14, int(9000 / f)) + 1): y += np.sin(np.pi * k * .21) / k ** 1.5 * np.sin(2 * np.pi * k * f * np.sqrt(1 + .00009 * k * k) * t + r.uniform(0, .4)) * np.exp(-t * (1.1 + .75 * k) * (f / 440) ** .4)
			reel.lay(y * np.minimum(t / .004, 1) * gate(n, .004, .5), sec(at) + r.normal(0, .008), -.45 + .16 * j, hard)
	return reel
def play_alone():				# one sine and hardly anything else, and a hand that is not quite sure
	r = dice('alone'); reel = Reel(); t0 = sec(ALONE[0][0]) - .4; n = span(sec(ALONE[-1][0]) + 1.5 - t0); t = t0 + np.arange(n) / SR; pitch = np.full(n, float(key(ALONE[0][1]))); loud = np.zeros(n); level = 0.0; before = pitch[0]
	for b, name, v, slow in ALONE:
		at = sec(b) + r.normal(0, .02); x = np.clip((t - at) / (slow * .8), 0, 1); x = x * x * (3 - 2 * x); m = key(name); over = .22 * np.sign(m - before) * np.exp(-np.maximum(t - at - slow * .8, 0) / .13) * (t > at + slow * .5) * np.clip((t - at - slow * .5) / (.3 * slow), 0, 1); pitch += (m - before) * x + over; before = m
		y = np.clip((t - at) / (.32 if v else 1.1), 0, 1); loud += (v - level) * y * y * (3 - 2 * y); level = v
	a, z, c = MISSED; pitch += c / 100 * np.clip((t - sec(a)) / .8, 0, 1) * np.clip((sec(z) + .5 - t) / .5, 0, 1); still = np.zeros(n)
	for b, name, v, slow in ALONE: d = t - sec(b) - slow; still = np.where(d > 0, np.clip((d - .15) / .9, 0, 1), still)
	wob = 27 * still * np.sin(2 * np.pi * np.cumsum(4.9 + .35 * drift(n, r, 1, .8)) / SR); turn = turns(hz(pitch) * cents(wob + drift(n, r, 6, 1.1))); breath = 1 + .10 * drift(n, r, 1, 1.4) + .07 * np.sin(2 * np.pi * 4.9 * t)
	y = np.sin(2 * np.pi * turn) + (.10 + .10 * loud) * np.sin(4 * np.pi * turn + .6) + (.03 + .06 * loud) * np.sin(6 * np.pi * turn + 1.1) + .02 * np.sin(8 * np.pi * turn); reel.lay(y * loud ** 1.2 * breath * gate(n, .1, .5), t0, -.12); return reel
def play_glass():				# what is left of the chords when nearly everybody has gone home
	r = dice('glass'); reel = Reel()
	for slot in range(1, 4):
		for b, long, m in voices(slot, 160, 193):
			t0 = sec(b) - .3 + r.uniform(0, .5); n = span(sec(b + long) - t0 + 1.8); t = np.arange(n) / SR; f = float(hz(m + 12))
			for c, p in ((-2.6, -.6), (2.2, .6)): w = 2 * np.pi * turns(f * cents(c + drift(n, r, 2, .6)), r); reel.lay((np.sin(w) + .10 * np.sin(2 * w) + .05 * np.sin(3 * w)) * (1 + .18 * np.sin(2 * np.pi * r.uniform(3.2, 4.4) * t)) * gate(n, 1.4, 2.0), t0, p, (.9, .8, .7)[slot - 1])
	return reel
def play_drum():				# felt
	r = dice('drum'); reel = Reel()
	def hit(m, hard): n = span(2.2); t = np.arange(n) / SR; f = float(hz(m)); g = f * (1 + .035 * np.exp(-t / .05)); w = 2 * np.pi * turns(g); return (np.sin(w) * np.exp(-t / .62) + .5 * np.sin(1.504 * w + 1) * np.exp(-t / .42) + .28 * np.sin(1.99 * w + 2) * np.exp(-t / .30) + .12 * np.sin(2.44 * w) * np.exp(-t / .2)) * np.minimum(t / (.012 - .005 * hard), 1) ** 2 * hard * gate(n, .002, .8)
	for b, name, hard in DRUM: reel.lay(hit(key(name), hard * r.uniform(.95, 1.05)), sec(b) + r.normal(0, .006), .15)
	for a, z, name, hard in ROLLS:
		t = sec(a)
		while t < sec(z) - .05: x = (t - sec(a)) / (sec(z) - sec(a)); reel.lay(hit(key(name), hard * (.12 + .88 * x ** 1.8) * r.uniform(.75, 1)) * .55, t, .15); t += r.uniform(.085, .115)
	return reel
def play_odds():				# what else there is in an old studio: bells played backwards, a tree of tiny ones, wind out of a box, and somebody who winds up the music box
	r = dice('odds'); reel = Reel()
	for b, chord, hard in ((18, 'A4 D5 E5', .8), (32, 'E5', .5), (64, 'A4 E5', .6), (111, 'A4 D5 A5', 1.0), (135, 'A4 C5', .6), (202, 'G4 D5', .55)):		# they run towards these beats
		for v in chord.split(): y = box_note(key(v), .55, r, r.normal(0, 4), .55)[:, ::-1]; n = y.shape[1]; keep = min(n, span(2.6)); y = y[:, n - keep:] * np.linspace(0, 1, keep) ** 1.5; reel.lay(y, sec(b) - keep / SR + .012, 0, hard * .9)
	for b, hard in ((111.05, .5), (144.1, .8)):
		for i in range(26): m = 103 - i * .72 + r.normal(0, .35); reel.lay(box_note(m, .32, r, 0, .6), sec(b) + i * .052 + r.normal(0, .012), np.clip(-.6 + i * .05, -.8, .8), hard * .34 * (1 - i / 34))
	for turn in range(3):		# krrk, krrk, krrk
		for i in range(7): n = span(.05); t = np.arange(n) / SR; p = r.uniform(.94, 1.06); reel.lay((np.sin(2 * np.pi * 1730 * p * t) * np.exp(-t / .004) + .7 * np.sin(2 * np.pi * 2890 * p * t + 1) * np.exp(-t / .0026) + .5 * np.sin(2 * np.pi * 640 * p * t) * np.exp(-t / .008)) * np.minimum(t / .0006, 1), sec(15.6 + turn * .72) + .046 * i + r.normal(0, .003), -.3, .26 * (.6 + .06 * i))
	for i, m in enumerate((81, 88, 74, 86, 79, 69, 76, 67, 62, 64)):		# a machine that is asked something, and has to think
		n = span(.16); t = np.arange(n) / SR; reel.lay(np.sin(2 * np.pi * turns(float(hz(m)) * (1 + .5 * np.exp(-t / .012)))) * np.exp(-t / .045) * np.minimum(t / .003, 1), sec(92.55) + .118 * i + .012 * i * i, (-.6, .6)[i % 2], .34 - .015 * i)
	wind = airy(r, 260, 1500)
	for a, z, off, hard in ((105.5, 111, 113.5, .55), (140.5, 144.2, 148, .75), (157, 163.5, 172, .20), (171, 178, 185, .26), (183, 188, 193, .20), (198, 202, 204.5, .30)):
		n = span(sec(off) - sec(a)); i = (int(sec(a) * SR) + np.arange(n)) % N; x = np.interp(np.arange(n) / n, (0, (sec(z) - sec(a)) / (sec(off) - sec(a)), 1), (0, 1, 0)); reel.lay(wind[:, i] * (np.sin(x * np.pi / 2) ** 2.6) * hard * .5, sec(a))
	return reel


# ==== THE ROOMS ==============================================================================================================================================
HERTZ = np.fft.rfftfreq(N, 1 / SR)
def through(x, h): return np.fft.irfft(np.fft.rfft(x, axis=-1) * h, N, axis=-1).astype(np.float32)			# round the ring, so that nothing is cut off at the end
def airy(r, lo, hi): return np.stack([(lambda y: y / y.std())(through(r.standard_normal(N), shelf(lo, hi))) for _ in range(2)])
def shelf(lo=0, hi=0, o=2): return (1 / np.sqrt(1 + (lo / np.maximum(HERTZ, .01)) ** (2 * o)) if lo else 1.0) * (1 / np.sqrt(1 + (HERTZ / hi) ** (2 * o)) if hi else 1.0)
def around(hertz, phase=0.0): return np.sin(2 * np.pi * (round(hertz * N / SR) * np.arange(N) / N + phase))			# goes round a whole number of times
def wander(r, lo, hi):			# goes about between two speeds, and is back at the end where it was at the beginning
	s = np.zeros(len(HERTZ), complex); m = (HERTZ >= lo) & (HERTZ <= hi); s[m] = r.standard_normal(m.sum()) + 1j * r.standard_normal(m.sum()); y = np.fft.irfft(s, N); return y / y.std()
def bent(x, late):				# a tape read later than it was written, by more or by less
	p = np.arange(N) - late; i = np.floor(p).astype(np.int64); r = (p - i).astype(np.float32); a, b, c, d = (np.take(x, i + j, mode='wrap') for j in (-1, 0, 1, 2)); return ((((3 * (b - c) + d - a) * r + 2 * a - 5 * b + 4 * c - d) * r + c - a) * r) * .5 + b
def slip(speed): s = np.fft.rfft(speed); s[0] = 0; s[1:] /= 2j * np.pi * np.arange(1, len(s)) / N; return np.fft.irfft(s, N)			# from how fast the tape runs to how far behind it is, in samples
def tape(r, slow, fast, more=0): return slip(np.log(2) / 1200 * (slow * (.75 * wander(r, .25, .9) + .5 * around(.55, r.random())) + fast * (.6 * wander(r, 4, 9) + .7 * around(7.3, r.random())) + more))
def ensemble(x):				# three bucket brigades, one slow and one fast hand on each
	y = [bent(x, SR * (.0058 + .00155 * around(.61, p / 3) + .00016 * around(6.1, p / 3 + .1))) for p in range(3)]; return np.stack([y[0] + .62 * y[1] + .18 * y[2], y[2] + .62 * y[1] + .18 * y[0]]) / 1.5
def chorus(x): return np.stack([x[0] + .8 * bent(x[1], SR * (.0074 + .0021 * around(.47))), x[1] + .8 * bent(x[0], SR * (.0081 + .0021 * around(.47, .5)))]) * .7
def echo(x, beat, again, dark):	# a loop of tape inside the loop of tape: left, right, left, and darker every time
	back = again / (1 + (HERTZ / dark) ** 2) / np.sqrt(1 + (190 / np.maximum(HERTZ, .01)) ** 2) * np.exp(-2j * np.pi * HERTZ * beat); s = np.fft.rfft((x[0] + x[1]) * .7); one = s * back / (1 - back ** 2); return np.stack([np.fft.irfft(one + .3 * one * back, N), np.fft.irfft(one * back + .3 * one, N)]).astype(np.float32)
def hall(r):					# a large plate in a larger cellar: noise that dies away, the high part of it sooner
	n = span(6.0); t = np.arange(n) / SR; f = np.fft.rfftfreq(n, 1 / SR); out = np.zeros((2, N), np.float32); edges = (0, 180, 350, 700, 1400, 2800, 5600, 24000); long = (2.6, 3.3, 3.5, 3.1, 2.4, 1.6, .9); high = (.55, .85, 1, .95, .72, .42, .18)
	both = r.standard_normal(n)
	for side in range(2):
		s = np.fft.rfft(.66 * both + .75 * r.standard_normal(n)); y = np.zeros(n)
		for a, b, l, g in zip(edges, edges[1:], long, high): y += np.fft.irfft(s * (f >= a) * (f < b), n) * 10 ** (-3 * t / l) * g
		y *= 1 - np.exp(-t / .028)
		for _ in range(11): i = span(r.uniform(.008, .085)); y[i] += r.choice((-1, 1)) * r.uniform(1.5, 4) * np.exp(-i / SR / .05)
		y *= gate(n, .0005, 1.5); out[side, span(.024):span(.024) + n] = y / np.sqrt((y * y).sum())
	return out


# ==== WHAT IT MEASURES ========================================================================================================================================
def weighed(x):					# as loud as the ear has it (ITU-R BS.1770)
	z = np.exp(-2j * np.pi * HERTZ / SR); return through(x, (1.53512485958697 - 2.69169618940638 * z + 1.19839281085285 * z * z) / (1 - 1.69065929318241 * z + .73248077421585 * z * z) * (1 - 2 * z + z * z) / (1 - 1.99004745483398 * z + .99007225036621 * z * z))
def lufs(x, gated=True, raw=False):
	w = x if raw else weighed(x); hop = SR // 10; p = (w.astype(np.float64) ** 2).sum(0)[:N // hop * hop].reshape(-1, hop).mean(1); p = (p + np.roll(p, -1) + np.roll(p, -2) + np.roll(p, -3)) / 4; db = lambda q: -.691 + 10 * np.log10(max(q, 1e-12))
	if not gated: return db(p.mean())
	p = p[p > 10 ** ((-70 + .691) / 10)]; return db(p[p > p.mean() * .1].mean()) if len(p) else -99.0


# ==== TOGETHER ================================================================================================================================================
def mix(stems=''):
	off = 95 * np.interp(np.arange(N) / SR, (sec(158.3), sec(159.6), sec(160.6), sec(161.6)), (0, .7, 1, 0)) ** 1.5			# nobody came, and somebody switches the orchestra off: its tape runs down
	r = dice('tape'); t0 = time.time(); dry = np.zeros((2, N), np.float32); wet = np.zeros((2, N), np.float32); onto = np.zeros((2, N), np.float32); fact = {}
	for who, (loud, far, again, slow, fast) in DESK.items():
		x = globals()['play_' + who]().x
		if who == 'machine': x = ensemble(x.sum(0)); x = x * .75 + .55 * through(x, shelf(900, 9000)); x = (x + .5 * np.stack([bent(x[i], SR * (.0017 + .0014 * around(.047, .08 * i))) for i in (0, 1)])) / 1.25
		if who == 'warm': x = chorus(x)
		if who in ('machine', 'warm', 'choir', 'glass'): x = through(x, shelf(130, 0, 1))
		if who in FADERS: b, d = zip(*FADERS[who]); x = x * np.interp(np.arange(N) / SR, sec(np.array(b)), 10 ** (np.array(d) / 20)).astype(np.float32)
		late = tape(r, slow, fast, -off if who in ('fiddles', 'machine', 'warm', 'brass', 'choir', 'harp') else 0); x = np.stack([bent(x[0], late), bent(x[1], late)]); x *= 10 ** ((loud - lufs(x)) / 20)
		dry += x; wet += x * far; onto += x * again; fact[who] = x if stems else None; print('SCORE  %-8s %5.1f LUFS, %.2f at most, %3.0f s' % (who, lufs(x), np.abs(x).max(), time.time() - t0), flush=True)
	again = echo(onto, sec(65) - sec(64.25), .56, 2600); wet = through(wet + again * .35, shelf(170, 9000)); room = np.fft.rfft(hall(r), axis=-1); wide = np.stack([wet[0] + .35 * wet[1], wet[1] + .35 * wet[0]]); hum = through(wide, room) * .95
	x = dry + again + hum + airy(r, 900, 6500) * 10 ** (-64 / 20)
	# the master: a tape machine that somebody leans against once (in the odd bar), a little too much signal on it, and not much above ten kilohertz
	speed = 6.0 * wander(r, .2, .7) + 3.5 * around(.79, .2) + 1.3 * wander(r, 5, 9); t = np.arange(N) / SR; a, z = sec(92.7), sec(94.9); speed -= 74 * np.exp(-(((t - (a + z) / 2) / ((z - a) / 3.1)) ** 2)); late = slip(np.log(2) / 1200 * speed); x = np.stack([bent(x[0], late), bent(x[1], late)])
	x *= 10 ** ((-18.0 - lufs(x)) / 20); x = through(x, shelf(28) * (1 + .22 / (1 + (HERTZ / 140) ** 2)) * (1 + .75 * HERTZ ** 2 / (HERTZ ** 2 + 3200 ** 2))); up = 1 + .5 * (HERTZ / 3500) ** 2 / (1 + (HERTZ / 3500) ** 2); x = through(x, up); x = (np.tanh(1.25 * x + .06) - np.tanh(.06)) / 1.25; x = through(x, shelf(22, 11500, 1) / up)
	x *= 10 ** ((LOUD - lufs(x)) / 20); return x, fact

def keep(x, file):				# sixteen bits, with a throw of two dice under the last one
	d = np.random.default_rng([SEED, 16]); y = np.clip(np.round(x.T.astype(np.float64) * 32767 + d.random((N, 2)) - d.random((N, 2))), -32768, 32767).astype('<i2'); os.makedirs(os.path.dirname(file), exist_ok=True)
	with wave.open(file, 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(y.tobytes())
	return y

def proof(y):					# is there a place where the end meets the beginning? One cannot tell, if it is like any other place
	x = y.astype(np.float64) / 32767; r = np.random.default_rng(7); two = np.concatenate([x[-SR:], x[:SR]]); jump = lambda q, i: np.abs(q[i] - q[i - 1]).max(); bend = lambda q, i: np.abs(q[i + 1] - 2 * q[i] + q[i - 1]).max(); here = (jump(two, SR), max(bend(two, SR - 1), bend(two, SR))); there = r.integers(2 * SR, N - 2 * SR, 4000)
	def high(q): s = np.abs(np.fft.rfft(q.sum(1) * np.hanning(len(q)))) ** 2; f = np.fft.rfftfreq(len(q), 1 / SR); return 10 * np.log10(s[f > 6000].sum() / s.sum() + 1e-12)
	a = np.array([jump(x, i) for i in there]); b = np.array([bend(x, i) for i in there]); c = np.array([high(x[i - 1024:i + 1024]) for i in there[:600]]); s = high(two[SR - 1024:SR + 1024]); steps = [10 * np.log10((q ** 2).mean() + 1e-12) for q in np.split(two, 20)]
	print('SCORE  the seam: step %.5f (elsewhere %.5f in the middle, %.5f at most), bend %.5f (%.5f, %.5f)' % (here[0], np.median(a), a.max(), here[1], np.median(b), b.max())); print('SCORE  above 6 kHz in the 43 ms around it %.1f dB (elsewhere %.1f, from %.1f to %.1f)' % (s, np.median(c), c.min(), c.max())); print('SCORE  every tenth of a second around it: ' + ' '.join('%.1f' % v for v in steps))


if __name__ == '__main__':
	rest = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []; stems = rest[rest.index('--stems') + 1] if '--stems' in rest else ''
	print('SCORE  %d beats, %.1f to %.1f in a minute, %.1f on the whole; stretched by %.4f to fit into %d samples, %.1f s' % (BEATS, _pace.min() / STRETCH, _pace.max() / STRETCH, BEATS / (N / SR) * 60, STRETCH, N, N / SR)); print('SCORE  ' + ', '.join('%s from %.1f s' % (n, sec(b)) for n, b in PARTS))
	x, fact = mix(stems); y = keep(x, OUT); print('SCORE  %.2f LUFS, %.2f dB at most, %s' % (lufs(x), 20 * np.log10(np.abs(x).max()), hashlib.sha256(open(OUT, 'rb').read()).hexdigest())); proof(y)
	if stems:
		for who, s in fact.items(): keep(s, os.path.join(stems, who + '.wav'))
