"""The six friends as they look from the advertisements: cut out of their illustrations, whatever is sharp taken out of their hands, and the tool of their trade put there instead.
python tools/ads/friends.py <folder with the illustrations>       writes tools/signs_art/friends/<id>.webp: two dots to a point of the illustration, with MORE points of room on every side and TOP points above.
Needed only once; everything else is painted from those pictures."""
import os, sys
import numpy as np
import pen, toon
from ink import *

K = 2; MORE = 260; TOP = 640; FILES = {"otto": "otto-sprite", "ciaran": "ciaran", "dax": "dax", "roland": "roland", "turtle": "billys-turtle", "ottobot": "otto-bot"}

# What goes (OUT) and the fingers that stay in front of what comes (FRONT), all of it along the middle of the dark lines. Points of the illustration, a soft curve through them.
DAX_OUT = ["0 0 240 0 240 170 262 300 284 400 297 450 306 500 318 534 345 546 396 548 428 562 428 602 408 634 380 641 371 655 346 664 330 676 326 712 300 730 214 722 203 727 160 748 0 748", "336 756 352 764 360 786 366 812 372 838 388 836 404 846 412 868 408 900 396 926 340 934 286 920 280 880 300 856 330 850"]
DAX_FRONT = ["206 720 214 713 226 711 246 716 280 717 318 716 330 730 340 762 347 776 350 790 353 806 349 822 349 836 336 849 314 859 288 861 262 853 247 837 234 822 232 806 218 794 211 779 212 764 206 748 204 734", "321 748 320 728 324 704 332 686 338 672 350 665 366 665 380 674 388 690 388 706 382 722 374 742 362 759 346 767 330 762"]
ROLAND_OUT = ["0 440 60 455 146 588 166 663 204 662 200 690 184 704 176 716 172 742 150 748 122 751 90 757 0 757", "178 756 204 758 216 766 224 784 236 802 236 822 262 822 270 850 256 878 226 886 200 878 198 852 214 844", "1040 470 980 514 878 660 863 748 830 750 824 776 842 794 850 800 852 836 880 840 916 832 946 840 1040 838", "812 862 806 880 800 892 794 902 789 920 793 938 778 938 764 956 764 986 784 1008 816 1006 838 990 838 966 818 950 820 900 824 866"]
ROLAND_FRONT = ["110 764 111 752 119 742 132 735 150 734 172 737 184 752 184 766 197 768 206 775 208 786 215 793 220 804 220 814 226 824 226 836 218 847 206 855 190 857 176 851 162 848 152 836 146 824 134 814 128 802 122 788 114 778", "172 744 172 728 177 713 188 703 203 700 216 704 220 720 214 742 208 758 196 769 184 768 176 760",
	"848 832 856 823 870 818 886 820 906 827 920 840 928 856 928 874 920 889 916 906 909 921 894 931 885 943 870 957 850 965 834 967 822 959 812 948 804 934 800 918 803 905 813 897 811 884 814 871 824 864 838 860", "803 836 806 816 813 803 826 796 839 799 846 808 847 826 844 848 838 861 825 866 812 861 805 850"]
TURTLE_OUT = ["846 440 852 398 880 366 905 342 960 322 1042 329 1100 380 1125 460 1120 545 1100 574 1064 594 1046 592 1040 586 1010 589 985 584 960 575 937 561 928 545 900 520 874 500 860 490 850 470"]
TURTLE_FRONT = ["847 520 852 494 864 480 880 473 902 471 920 472 932 480 938 494 938 510 932 525 925 535 934 552 935 570 928 583 912 591 884 591 862 577 851 552"]


def curve(q):
    """A closed soft line through points: "x y x y …"."""
    v = np.array(q.split(), float).reshape(-1, 2); p0, p2, p3 = np.roll(v, 1, 0), np.roll(v, -1, 0), np.roll(v, -2, 0); t = np.linspace(0, 1, 9)[:-1][:, None, None]; f = 0.5 * (2 * v + (p2 - p0) * t + (2 * p0 - 5 * v + 4 * p2 - p3) * t * t + (3 * v - p0 - 3 * p2 + p3) * t ** 3); return f.transpose(1, 0, 2).reshape(-1, 2)


def friend(who, where):
    a = load(os.path.join(where, FILES[who] + ".png")); a[..., 3] = np.clip(a[..., 3] / (249 / 255.0), 0, 1); h, w = a.shape[:2]; W, H = (w + 2 * MORE) * K, (h + TOP + MORE) * K; big = np.zeros((H, W, 4), np.float32); big[TOP * K:(TOP + h) * K, MORE * K:(MORE + w) * K] = resize(a, w * K, h * K); return big


def area(a, lines, hard=False): return np.max([pen.fill(a.shape[1], a.shape[0], pen.moved([(np.array(q.split(), float).reshape(-1, 2) if hard else curve(q), True)], K, (MORE * K, TOP * K))) for q in lines], 0)
def cut(a, lines): b = a.copy(); b[..., 3] *= 1 - area(a, lines, True); return b


def grip(a, body, things, lines, line=4.0):
    """What is held laid over the body, and the fingers of `a` over that, with a dark line of their own wherever they lie on it."""
    held = np.zeros_like(a)
    for t in things: held = hold(held, *t)
    m = area(a, lines); b = a.copy(); b[..., 3] *= m; on = blur(held[..., 3], K); r = np.clip(grow(m, line * K) - 1 + grow(1 - m, line * 0.8 * K), 0, 1) * on * grow(b[..., 3], line * K); return over(over(over(body, held), b), tint(r, toon.INK))


def hold(a, s, x, y):
    """Puts a thing down so that its middle lies at (x, y) of the illustration."""
    h, w = a.shape[:2]; X, Y = round((x + s.reach[0] + MORE) * K), round((y + s.reach[1] + TOP) * K); layer = np.zeros_like(a); x0, y0, x1, y1 = max(0, X), max(0, Y), min(w, X + s.w), min(h, Y + s.h); layer[y0:y1, x0:x1] = s.a[y0 - Y:y1 - Y, x0 - X:x1 - X]; return over(a, layer)


def paint(who, where):
    a = friend(who, where); empty = np.zeros_like(a)
    if who == "dax": return grip(a, cut(a, DAX_OUT), [(toon.joystick(-18, K), 327, 782)], DAX_FRONT)
    if who == "roland": return grip(a, cut(a, ROLAND_OUT), [(toon.comb(-31, K), 194, 782), (toon.clippers(23.6, K), 850, 874)], ROLAND_FRONT)
    if who == "turtle": return hold(grip(a, cut(a, TURTLE_OUT), [(toon.bun(14, K), 998, 462)], TURTLE_FRONT), toon.toque(-13, K), 452, 122)
    if who == "ciaran": return hold(a, toon.tophat(-7, K), 520, 108)
    if who == "otto": return over(hold(empty, toon.lollipop(-34, K, long=300), 312, 890), a)
    if who == "ottobot": return over(hold(empty, toon.spanner(21, K, long=262), 1040, 800), a)
    return a


if __name__ == "__main__":
    os.makedirs(ART + "friends", exist_ok=True)
    for who in sys.argv[2].split(",") if len(sys.argv) > 2 else FILES: b = paint(who, sys.argv[1]); save(ART + "friends/%s.webp" % who, b, 96); print(who, b.shape)
