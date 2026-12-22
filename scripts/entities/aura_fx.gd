class_name AuraFX
extends Node2D

# Lightweight procedural pixel-particle VIP Aura visualizer.
# Purely cosmetic — gives ZERO combat/PvP advantage!
# Respects GameState.settings["low_perf"] and works both on the Player and in Shop preview.

var effect_id: String = "none"
var enabled: bool = true
var _particles: Array = []
var _spawn_acc: float = 0.0
var _bolt_timer: float = 0.0
var _bolt_pts: PackedVector2Array = PackedVector2Array()

func set_effect(eid: String, is_on: bool = true) -> void:
	effect_id = eid
	enabled = is_on
	if effect_id == "none" or not enabled:
		_particles.clear()
		_bolt_pts = PackedVector2Array()
		queue_redraw()

func _process(delta: float) -> void:
	if not enabled or effect_id == "none":
		return
	var low_perf: bool = bool(GameState.settings.get("low_perf", false))
	var max_p: int = 8 if low_perf else 22
	var spawn_rate: float = 0.14 if low_perf else 0.065

	_spawn_acc += delta
	while _spawn_acc >= spawn_rate and _particles.size() < max_p:
		_spawn_acc -= spawn_rate
		_spawn_particle()

	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p["pos"] = p["pos"] + p["vel"] * delta
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			_particles.remove_at(i)

	if effect_id == "lightning_aura":
		_bolt_timer -= delta
		if _bolt_timer <= 0.0:
			_bolt_timer = 0.28 if low_perf else 0.16
			_gen_bolt()
	queue_redraw()

func _spawn_particle() -> void:
	var ang: float = randf() * TAU
	var rad: float = randf_range(5.0, 14.0)
	var pos := Vector2(cos(ang) * rad, sin(ang) * rad - 4.0)
	var vel := Vector2(randf_range(-8.0, 8.0), -24.0)
	var col := Color("#ff802e")
	var sz: float = 2.0
	var life: float = 0.7

	match effect_id:
		"fire_aura":
			col = Color("#ff6b26") if randf() < 0.6 else Color("#ffe054")
			vel = Vector2(randf_range(-10, 10), randf_range(-34, -18))
			sz = randf_range(1.6, 2.8)
		"ice_aura":
			col = Color("#8ef2ff") if randf() < 0.6 else Color("#ffffff")
			vel = Vector2(randf_range(-12, 12), randf_range(8, 22))
			pos.y -= 14.0
			sz = randf_range(1.5, 2.5)
		"shadow_aura":
			col = Color("#8e3de0") if randf() < 0.6 else Color("#2f1b47")
			vel = Vector2(randf_range(-14, 14), randf_range(-20, -6))
			sz = randf_range(2.2, 3.6)
			life = 0.9
		"royal_aura":
			col = Color("#ffd447") if randf() < 0.7 else Color("#fff8cc")
			vel = Vector2(cos(ang) * 10.0, -14.0)
			sz = randf_range(1.5, 2.6)
		"lightning_aura":
			col = Color("#8cf5ff")
			vel = Vector2(randf_range(-18, 18), randf_range(-18, 18))
			life = 0.35
			sz = 1.6
		"ghost_trail":
			col = Color("#7dffd4")
			vel = Vector2(randf_range(-6, 6), randf_range(-10, -2))
			sz = randf_range(2.0, 3.2)
			life = 0.85
		"cosmic_aura":
			col = Color("#a89cff") if randf() < 0.5 else (Color("#ff8ce8") if randf() < 0.5 else Color("#ffffff"))
			vel = Vector2(cos(ang) * 14.0, sin(ang) * 10.0)
			sz = randf_range(1.2, 2.2)
			life = 0.95
		"dragon_flame":
			col = Color("#ff3b3b") if randf() < 0.5 else (Color("#ffaa2b") if randf() < 0.6 else Color("#362626"))
			vel = Vector2(randf_range(-16, 16), randf_range(-38, -20))
			sz = randf_range(2.0, 3.6)
			life = 0.75

	_particles.append({"pos": pos, "vel": vel, "col": col, "size": sz, "life": life, "max_life": life})

func _gen_bolt() -> void:
	_bolt_pts = PackedVector2Array()
	var a: float = randf() * TAU
	var cur := Vector2(cos(a) * 11.0, sin(a) * 11.0 - 6.0)
	_bolt_pts.append(cur)
	for i in range(4):
		cur += Vector2(randf_range(-7.0, 7.0), randf_range(-5.0, 5.0))
		_bolt_pts.append(cur)

func _draw() -> void:
	if not enabled or effect_id == "none":
		return
	# Subtle base halo ring under hero
	var eff: Dictionary = SkinCatalog.get_effect(effect_id)
	var ec: Color = eff.get("color", Color("#ffe066"))
	draw_arc(Vector2(0, 4), 11.0, 0.0, TAU, 16, Color(ec.r, ec.g, ec.b, 0.35), 1.6)
	for p in _particles:
		var c: Color = p["col"]
		c.a = clampf(float(p["life"]) / maxf(float(p["max_life"]), 0.01), 0.0, 1.0)
		var sz: float = float(p["size"])
		var pos: Vector2 = p["pos"]
		if effect_id == "cosmic_aura" or effect_id == "royal_aura":
			draw_rect(Rect2(pos.x - sz * 0.5, pos.y - sz * 0.5, sz, sz), c)
		else:
			draw_circle(pos, sz, c)
	if effect_id == "lightning_aura" and _bolt_pts.size() >= 2:
		draw_polyline(_bolt_pts, Color("#c7fcff"), 1.6)
