class_name Sfx
## Sounds, but no music: a rumble, a splash, a burp. All of them are worked out from sums by tools/make_sounds.py.
## They are heard by how near they are to whoever is nearest. "Sounds" in the settings says how loud.

const NEAR := 14.0
const FAR := 170.0
static var _made := {}
static var heard := {}			# how often each was asked for, for the tests


static func play(id: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	heard[id] = int(heard.get(id, 0)) + 1; if DisplayServer.get_name() == "headless": return
	var tree := Engine.get_main_loop() as SceneTree; var far := INF; for h in Human.all: far = minf(far, (h.camera.cam.global_position if h.camera and h.camera.cam else h.global_position).distance_to(at))
	if far > FAR: return
	if not _made.has(id): _made[id] = load("res://assets/sounds/%s.ogg" % id) if ResourceLoader.exists("res://assets/sounds/%s.ogg" % id) else null
	if _made[id] == null: return
	var p := AudioStreamPlayer.new(); p.stream = _made[id]; p.bus = "SFX"; p.pitch_scale = pitch; p.volume_db = db - 20.0 * log(maxf(far, NEAR) / NEAR) / log(10.0) - (9.0 * smoothstep(FAR * 0.6, FAR, far)); tree.root.add_child(p); p.play(); p.finished.connect(p.queue_free)
