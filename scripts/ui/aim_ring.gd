class_name AimRing extends Control
## A ring round whatever the tongue would stick to, so that it is always clear what will be licked.
var ui: GameUI
var who := 0
var at := Vector2.ZERO
var show := 0.0


func _process(dt: float) -> void:
	var m := ui.main; if m == null or m.human == null or m.camera == null: return
	var h := m.duo.human(who) if m.duo else m.human; if h == null: show = 0.0; queue_redraw(); return
	var t := h.tongue; var on := t.state == Tongue.IN and not t.goal.is_empty() and m.playing and ui.menu == null and h.state != Human.RIDE; show = move_toward(show, 1.0 if on else 0.0, dt * 7.0)
	if on: var p := m.duo.on_screen(who, t._goal_point()); if p == Vector2.INF: show = 0.0
	if on and show > 0.0: at = m.duo.on_screen(who, t._goal_point())
	queue_redraw()


func _draw() -> void:
	if show <= 0.01: return
	var r := 21.0 + 3.0 * sin(Time.get_ticks_msec() * 0.006); draw_arc(at, r, 0, TAU, 40, Color(0, 0, 0, 0.35 * show), 7.0, true); draw_arc(at, r, 0, TAU, 40, Color(1.0, 0.45, 0.55, show), 3.5, true); draw_circle(at, 3.0, Color(1, 1, 1, show))
