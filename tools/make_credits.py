"""Turns ATTRIBUTION.md into the plain text that the game shows under "Who made what".   python3 make_credits.py <project folder>"""
import re, sys
P = sys.argv[1].rstrip('/') + '/'; out = ["Stand-in shapes from a child's ideas. The real drawings come next.", '']
for l in open(P + 'ATTRIBUTION.md', encoding='utf8').read().split('\n'):
    if re.fullmatch(r'\|[-| ]+\|', l): continue
    if l.startswith('|'): l = ', '.join(c.strip() for c in l.strip('|').split('|') if c.strip())
    out.append(re.sub(r'^#+ ', '', l).replace('**', '').replace('`', '').replace('*', ''))
open(P + 'data/credits.txt', 'w', encoding='utf8').write('\n'.join(out).strip() + '\n')
