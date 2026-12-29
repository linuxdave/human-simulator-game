class_name UnShag extends Grass
## What grows on the hills of The Unplace: tufts of a carpet as deep as a meadow. They are laid out round the players exactly as the grass of the bay is.

var ground: UnLand
var _where := Vector2.ZERO


func grow(l: UnLand) -> void: ground = l; mat = UnKit.cloth("un_shag"); l.share(mat); set_amount(1.0)
## Round one or two pairs of eyes, in metres from the middle of the bed.
func _patch(r: int, k: Vector2i, s: float) -> MultiMeshInstance3D: var g := super(r, k, s); g.layers = Unplace.OWN; return g


## The space a patch takes up, or nothing at all where nothing grows.
func _box(r: int, k: Vector2i, s: float) -> AABB:
	var key := Vector3i(r, k.x, k.y); if _known.has(key): return _known[key]
	var a := Vector2(k) * s; var lo := INF; var hi := -INF; var bare := (a + Vector2.ONE * s * 0.5).length() > float(ground.plan.sky) + s * 0.6
	if not bare: for j in 9: for i in 9: var h := ground.height(a.x + s * i / 8.0, a.y + s * j / 8.0); lo = minf(lo, h); hi = maxf(hi, h)
	_known[key] = AABB() if bare or hi < -3.0 else AABB(Vector3(a.x - 0.5, lo - 1.0, a.y - 0.5), Vector3(s + 1.0, hi - lo + 2.6, s + 1.0)); return _known[key]
