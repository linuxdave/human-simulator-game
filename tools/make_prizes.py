"""What the winner gets, from 0 A.D. by Wildfire Games (CC BY-SA 3.0).
   python3 make_prizes.py <project folder> <0 A.D. art folder>      ->  assets/prizes
The tools are those of make_farm.py."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.argv = [sys.argv[0], sys.argv[1], sys.argv[2], '-']
src = open(os.path.join(HERE, 'make_farm.py')).read().split('SOUP = {}')[0].replace("'farm_'", "'prizes_'").replace("'farm_ao_'", "'prizes_ao_'").replace("assets/farm'), '0 A.D. by Wildfire Games, http://www.wildfiregames.com, and Windmill by ahedov, both CC", "assets/prizes'), '0 A.D. by Wildfire Games, http://www.wildfiregames.com, CC"); exec(src); SOUP = {}; LEAF = r'laurel'
q = gather('props/units/helmets/props/laurel_head.xml'); print([x['mesh'] for x in q], q[0]['tex']); m, leaf = material(q[0]['tex']); P.mats[m]['doubleSided'] = True; lo = min(x['p'][:, 1].min() for x in q); put('laurel', q, 1.0, sink=float(lo)); P.save('prizes')
v = np.concatenate([x['p'] for x in q]); print('size', v.min(0), v.max(0)); print(len(P.nodes), 'models', len(P.images), 'pictures', len(P.blob) // 1024, 'kB')
