class_name VillageNPC
extends CharacterBody2D

# Living village resident with distinct pixel-art look, daily schedule
# (work near workplace, stroll village square, rest at home), quest badge,
# and active village defense for Guards!

var npc_id: String = "merchant"
var role: String = "merchant"
var display_name: String = ""
var home_pos: Vector2 = Vector2.ZERO
var target_pos: Vector2 = Vector2.ZERO
var workplace_idx: int = -1

var _world: Node = null
var _sprite: Sprite2D
var _shadow: Sprite2D
var _anim_t: float = 0.0
var _anim_f: int = 0
var _wander_t: float = 1.5
var _attack_cd: float = 0.0

func setup(p_world: Node, p_npc_id: String, p_home: Vector2, p_workplace: int = -1) -> void:
	_world = p_world
	npc_id = p_npc_id
	var def: Dictionary = VillageCatalog.get_npc_def(npc_id)
	role = str(def.get("role", "merchant"))
	display_name = str(def.get("name_" + GameState.lang, npc_id))
	home_pos = p_home
	target_pos = p_home
	global_position = p_home
	workplace_idx = p_workplace

func _ready() -> void:
	collision_layer = 0
	collision_mask = 0

	_shadow = Sprite2D.new()
	_shadow.texture = SpriteFactory.shadow_tex
	_shadow.position = Vector2(0, 7)
	_shadow.scale = Vector2(0.85, 0.78)
	add_child(_shadow)

	_sprite = Sprite2D.new()
	_sprite.texture = SkinSpriteBuilder.get_npc_frame(npc_id, 0)
	_sprite.position = Vector2(0, -8)
	add_child(_sprite)

func _physics_process(delta: float) -> void:
	if _world == null or _world.is_paused:
		return
	var dist_p: float = global_position.distance_to(_world.player.global_position)
	if dist_p > 380.0:
		return # CPU optimization far from player

	_attack_cd = maxf(0.0, _attack_cd - delta)

	# Guards actively fight nearby raiders/monsters!
	if role == "guard":
		var foe: Node2D = _world.find_nearest_enemy(global_position, 140.0)
		if foe != null:
			var d: float = global_position.distance_to(foe.global_position)
			if d > 28.0:
				velocity = (foe.global_position - global_position).normalized() * 56.0
				_move_and_anim(delta)
			else:
				velocity = Vector2.ZERO
				if _attack_cd <= 0.0:
					_attack_cd = 1.05
					foe.take_damage(14.0, (foe.global_position - global_position).normalized() * 70.0, false)
					SoundManager.play_sfx("attack", 0.12)
			return

	# Daily schedule:
	# - Morning/Day (0.25..0.72): work near assigned workplace or patrol home
	# - Evening (0.72..0.85): stroll near village square (gen.npc_pos)
	# - Night (0.85..0.25): rest near home_pos
	_wander_t -= delta
	if _wander_t <= 0.0:
		_wander_t = randf_range(2.2, 4.8)
		var anchor: Vector2 = home_pos
		var t: float = GameState.time_of_day
		if t >= 0.25 and t < 0.72 and workplace_idx >= 0 and workplace_idx < GameState.placed_buildings.size():
			var b: Dictionary = GameState.placed_buildings[workplace_idx]
			anchor = Vector2(float(b["tx"]) * 24.0 + 12.0, float(b["ty"]) * 24.0 + 30.0)
		elif t >= 0.72 and t < 0.85 and _world.gen != null:
			anchor = _world.gen.npc_pos
		target_pos = anchor + Vector2(randf_range(-28.0, 28.0), randf_range(-20.0, 20.0))

	var diff: Vector2 = target_pos - global_position
	if diff.length() > 6.0:
		velocity = diff.normalized() * 32.0
		_move_and_anim(delta)
	else:
		velocity = Vector2.ZERO
		_sprite.texture = SkinSpriteBuilder.get_npc_frame(npc_id, 0)
	queue_redraw()

func _move_and_anim(delta: float) -> void:
	position += velocity * delta
	if absf(velocity.x) > 1.5:
		_sprite.flip_h = velocity.x < 0.0
	_anim_t += delta
	if _anim_t >= 0.26:
		_anim_t = 0.0
		_anim_f = 1 - _anim_f
		_sprite.texture = SkinSpriteBuilder.get_npc_frame(npc_id, _anim_f)

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var def: Dictionary = VillageCatalog.get_npc_def(npc_id)
	var nm: String = str(def.get("name_" + GameState.lang, npc_id))
	draw_string(font, Vector2(-18, -26), nm, HORIZONTAL_ALIGNMENT_CENTER, 36, 8, Color("#e8f5ff"))
	var qs: String = str(GameState.npc_quests.get(npc_id, {}).get("state", "avail"))
	if qs == "avail":
		draw_string(font, Vector2(-4, -35), "!", HORIZONTAL_ALIGNMENT_CENTER, 8, 12, Color("#ffd447"))
	elif qs == "active":
		draw_string(font, Vector2(-4, -35), "?", HORIZONTAL_ALIGNMENT_CENTER, 8, 11, Color("#7cf2ff"))
