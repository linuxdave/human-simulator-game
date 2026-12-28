class_name MuseStreetFurniture
extends RefCounted
## What is left of the furniture of the first city: its signs. Its trees of three balls on a stick, its lamps, benches and bushes were taken away in 0.24; what stands in the streets now is put there by DressCells.
## A name on two posts at the roadside, painted on both sides (see Signs).
static func street_sign(parent: Node3D, pos: Vector3, id: String, turn := 0.0, low := 2.3) -> void: Signs.on_posts(parent, id, pos, turn, low)
