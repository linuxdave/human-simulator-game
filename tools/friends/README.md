# How Otto's friends are made

Everything is made here, with Blender and numpy, out of soft forms (signed distances), painted by small functions. No picture from anywhere is used as a texture.

    blend -P tools/friends/make.py -- dax --look /somewhere/dax.png      # build one friend (about 20 s), then a picture of the finished file
    blend -P tools/friends/make.py -- dax --clay --look /somewhere/c.png  # only the clay, nothing is written (about 15 s); --close: near the head, --face: nearer still, --pose stand|up|sit: how the clothes take it; without --clay, --top shows him from above as well, as somebody taller sees him
    blend -P tools/friends/make.py                                        # all of them
    blend -P tools/friends/things.py -- --look /somewhere/t.png           # what they hold: wand, pad, comb, scissors, lolli

What comes out: `assets/friends/<id>.gltf` + `.bin`, `assets/friends/textures/<id>_*.webp/.jpg` with their `.import`, and a line in `assets/friends/friends.json` (`tall`, `hips`: the same as in `assets/people/people.json`; `tongue_out`: the tongue hangs out when he does nothing). Afterwards let Godot import once.

| file | what is in it |
| --- | --- |
| `kit.py` | the workshop: forms -> skin (`Piece`), fewer triangles, unfolding, painting (`Look`), bumps, soft shadows, the sheets, bones, shapes of the face, the glTF writer (`Gltf`), pictures (`studio`) |
| `boy.py` | the clay of a small boy: head, ears, nose, mouth, shirt, arms, fists, shorts, legs, socks, shoes, and which bone moves what |
| `face.py` | eyes, lids with lashes, brows, teeth, tongue |
| `hair.py` | hair in single locks, and the picture of strands they share |
| `friends.py` | `Friend`: what the four have in common (skin, how the mouth moves, clothes, shoes), and `Dax` |
| `ciaran.py`, `roland.py`, `otto.py` | the other three: measures, colours, hair, mouth, shoes, the cap |
| `make.py` | builds them; a new one goes into `ALL` |
| `things.py` | the things for their hands |
| `turtle.py`, `ottobot.py` | Billy's Turtle and OTTO-BOT: other clay, other joints, the same bones and the same faces |
| `odd_make.py` | builds these two: `blend -P tools/friends/odd_make.py -- turtle ottobot --size 2048` (each patch of skin is laid flat by itself, so that every plate and screw has its place on the sheet; lamps get a sheet of their own light) |
| `odd_things.py` | the turtle's small shell for the hand (`FriendHand`), his baker's cap and apron (`FriendWear`) |
| `odd_look.py` | a quick picture of clay with paint on it, before anything is baked |

## A body of your own

A body is a list of `Piece`s, a skeleton and one call. All bodies stand like the people of `assets/people` (arms half down, forearms a little forward), with the same 21 bones and no turned bones, so all 55 recorded movements fit. `+x` is his left, `+z` is where he looks, metres, `y` up.

    from kit import *
    from boy import AT, J, I, loft, along            # AT: where the joints are; change a copy for another build (J, I: the same as arrays, and the number of each bone)

    def belly(p): return egg(p, (0, 0.5, 0), (0.2, 0.2, 0.16))        # p: (n, 3) metres -> how far outside of it
    def green(l): l.fill(ink('#58a33a'), 0.6); l.on(0.4 * ss(0.05, 0.5, l.fold), ink('#24521a'))
    P = [Piece('belly', belly, ((-0.25, 0.25, -0.2), (0.25, 0.75, 0.2)), 0.0025, 6000, green, bones='spine', sheet='body')]
    for q in P: q.make()
    save_sheet('turtle', 'body', *bake('body', P, 2048))
    g = Gltf('turtle'); m = g.material('body', color='turtle_body_color.webp', surface='turtle_body_surface.webp', normal='turtle_body_normal.jpg')
    g.skeleton(AT, [g.mesh('m_body', [merged([a for q in P for a in surface(q, (), m)])])]); g.write()

`Piece(name, form, box, h, tris, paint, ...)`: `h` how fine it is scanned (1.5 to 2.5 mm), `tris` how many triangles stay, `bones` a name or a function `p -> (n, 21)` weights, `mirror=True` makes the other side as well, `bump` a height in metres for what is too fine for the form, `shapes={'blink': p -> p}` for faces, `cares(p)` 0..1 where triangles are needed most, `dense` more (or less) room on the sheet, `mesh=(p, t, n)` instead of a form for things that are already a mesh. `form` functions come from `tools/unplace/forms.py` (`egg`, `rod`, `rope`, `box`, `both` = melt together, `cut`, `inside`, `noise`).

In the game a body is found by its id: `Person.setup` takes `res://assets/friends/<id>.gltf` before `assets/people/`, `Person.sizes()` knows all sizes. A mesh called `m_face` with shapes of the names in `friends.SHAPES` and `m_eyes` gets a `FriendFace`: it blinks, looks, talks and makes faces (`person.face.mood("proud", 3.0)`). `FriendPose` keeps the heavy head up and the hands off the tummy.

`FriendHand.give(person, "wand")` puts a thing into the right fist (`true` as third: the left one), `FriendHand.take(person)` takes it away. Things are made for the place inside the fist: they go through it at 0, `+y` comes out beside the thumb, `+z` is where the forearm points. The game pad is another matter: it lies between both fists as long as they are close together (`FriendHand.align`), its middle at 0, buttons up, away from him along `+z`; when one hand goes elsewhere it stays in the left one.

## Things one learns only by doing

* Godot looks whether the text of a `.gltf` has changed, not the `.bin`. So the sum of the `.bin` stands in the `.gltf`.
* A mouth that is shut at rest is modelled a little open and closed by `rest`; every shape has to be made on top of that (`Friend.head_shapes`).
* Soft shadows are worked out with everything in its place; what moves away afterwards (a tongue that is pulled in) must not take part (`make.world`), or he gets a beard.
* The inside of a mouth has to be dark whatever shines on it: occlusion 0, rough, and almost a metal, because a metal has no light of its own. Anything else shows from the side as a grey stain on the cheek. The mask goes by depth, since the wall at the corners stands exactly on the outline.
* Between two frames a skeleton only knows what the movement wanted. Where the bones are after `FriendPose` one learns from the signal `skeleton_updated` or from a `BoneAttachment3D`.
* The hole for the neck is a line on the shirt, not a height (`Shirt.edge`). The sleeve begins as a ball round the shoulder joint, so that it stays put when the arm hangs down.
* A jaw that opens must turn about an axis from ear to ear and take the throat along, but not the tummy (`turtle.shut`). And skin that slides over a skull takes its light from the skull (`odd_make.follows`), or he gets a beard once more.
* Fringes and curls that make the face are drawn by hand after the picture (`Wig.drawn`), everything else is combed (`Wig.comb`) from a whorl. The whorl itself needs a few locks that begin on its far side and sweep across it, or from above one looks into a hole.

`tests/v26/friends.tscn` checks bodies, movements, faces and things; `tests/v26/friends_look.tscn` puts them next to each other in the light of the game and saves pictures.
