class_name GamePlayer
extends CharacterBody2D

var facing_dir: Vector2 = Vector2.DOWN
var facing_name: String = "down"
var move_input: Vector2 = Vector2.ZERO
var is_blocking: bool = false

var _dodge_timer: float = 0.0
var _dodge_cd: float = 0.0
var _dodge_dir: Vector2 = Vector2.ZERO
var _attack_cd: float = 0.0
var _swing_timer: float = 0.0
var _hurt_flash: float = 0.0
var _invuln_timer: float = 0.0
var _anim_timer: float = 0.0
var _anim_frame: int = 0
var _step_timer: float = 0.0
var _surv_tick: float = 0.0
var _world: Node = null

var _sprite: Sprite2D
var _shadow: Sprite2D
var _torch_light: Sprite2D
var _aura_fx: AuraFX
var _is_dead_pose: bool = false

func setup(p_world: Node) -> void:
	_world = p_world

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 7.0
	col.shape = shape
	add_child(col)

	_shadow = Sprite2D.new()
	_shadow.texture = SpriteFactory.shadow_tex
	_shadow.position = Vector2(0, 6)
	_shadow.scale = Vector2(0.85, 0.8)
	add_child(_shadow)

	_aura_fx = AuraFX.new()
	add_child(_aura_fx)

	_sprite = Sprite2D.new()
	_sprite.texture = SkinSpriteBuilder.get_skin_frame(GameState.selected_skin, "idle")
	_sprite.position = Vector2(0, -8)
	add_child(_sprite)

	GameState.appearance_changed.connect(_refresh_appearance)
	_refresh_appearance()

	_torch_light = Sprite2D.new()
	_torch_light.texture = SpriteFactory.light_tex
	_torch_light.modulate = Color(1.0, 0.72, 0.35, 0.55)
	_torch_light.scale = Vector2(1.4, 1.4)
	_torch_light.visible = false
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_torch_light.material = mat
	add_child(_torch_light)

func _physics_process(delta: float) -> void:
	if _world == null or _world.is_paused or _world.is_dead:
		return

	_attack_cd = maxf(0.0, _attack_cd - delta)
	_dodge_cd = maxf(0.0, _dodge_cd - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	_swing_timer = maxf(0.0, _swing_timer - delta)

	# Keyboard fallback for desktop testing
	var kb := Vector2(
		Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left"),
		Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	)
	var inp: Vector2 = move_input if move_input.length() > 0.08 else kb
	if inp.length() > 1.0:
		inp = inp.normalized()

	if _dodge_timer > 0.0:
		_dodge_timer -= delta
		velocity = _dodge_dir * 205.0
	else:
		var spd: float = _get_move_speed()
		velocity = inp * spd
		if inp.length() > 0.1:
			facing_dir = inp.normalized()
			if absf(inp.x) > absf(inp.y):
				facing_name = "right" if inp.x > 0 else "left"
			else:
				facing_name = "down" if inp.y > 0 else "up"

	move_and_slide()

	# Sprite animation using active skin (idle, walk, attack, hurt, death)
	if inp.length() > 0.1 or _dodge_timer > 0.0:
		_anim_timer += delta
		if _anim_timer >= 0.18:
			_anim_timer = 0.0
			_anim_frame = 1 - _anim_frame
		_step_timer -= delta
		if _step_timer <= 0.0 and _dodge_timer <= 0.0:
			_step_timer = 0.34
			SoundManager.play_sfx("step", 0.12)
	else:
		_anim_frame = 0
		_anim_timer = 0.0

	var anim_name: String = "idle"
	if _is_dead_pose:
		anim_name = "death"
	elif _hurt_flash > 0.0:
		anim_name = "hurt"
	elif _swing_timer > 0.0:
		anim_name = "attack"
	elif inp.length() > 0.1:
		anim_name = "walk_%d" % _anim_frame
	_sprite.texture = SkinSpriteBuilder.get_skin_frame(GameState.selected_skin, anim_name)
	if absf(facing_dir.x) > 0.15:
		_sprite.flip_h = facing_dir.x < 0.0

	if _hurt_flash > 0.0:
		_sprite.modulate = Color(1.0, 0.55, 0.55)
	elif is_blocking:
		_sprite.modulate = Color(0.7, 0.9, 1.0)
	else:
		_sprite.modulate = Color(1, 1, 1)

	# Torch glow if equipped or in hotbar
	var has_torch: bool = str(GameState.equipment.get("tool", "")) == "torch"
	_torch_light.visible = has_torch and (_world.is_night() or GameState.in_dungeon_id != "")
	if _torch_light.visible:
		var flick: float = 1.32 + sin(Time.get_ticks_msec() * 0.012) * 0.08
		_torch_light.scale = Vector2(flick, flick)

	# Survival tick every 0.5s
	_surv_tick += delta
	if _surv_tick >= 0.5:
		_update_survival(_surv_tick)
		_surv_tick = 0.0

	if _swing_timer > 0.0:
		queue_redraw()
	else:
		queue_redraw()

func _get_move_speed() -> float:
	var spd: float = 86.0
	if GameState.unlocked_perks.has("swift_step"):
		spd *= 1.12
	if is_blocking:
		spd *= 0.5
	var w_ratio: float = GameState.get_inventory_weight() / maxf(GameState.get_max_weight(), 1.0)
	if w_ratio > 1.0:
		spd *= 0.65
	if float(GameState.player_stats.get("fatigue", 0.0)) > 85.0:
		spd *= 0.8
	if float(GameState.player_stats.get("temp", 36.6)) < 34.5:
		spd *= 0.82
	return spd

func _update_survival(dt: float) -> void:
	var st: Dictionary = GameState.player_stats
	var mod: Dictionary = GameConstants.get_difficulty_modifiers(GameState.difficulty, GameState.custom_diff)
	var perk_resist: float = 0.6 if GameState.unlocked_perks.has("warm_blood") else 1.0
	var surv_lvl: float = float(GameState.skills.get("survival", 0))
	var skill_resist: float = maxf(0.6, 1.0 - surv_lvl * 0.04)

	# Hunger & Thirst gradual drain
	var h_drain: float = 0.14 * float(mod["hunger_rate"]) * perk_resist * skill_resist * dt
	var t_drain: float = 0.19 * float(mod["thirst_rate"]) * perk_resist * skill_resist * dt
	st["hunger"] = maxf(0.0, float(st.get("hunger", 100.0)) - h_drain)
	st["thirst"] = maxf(0.0, float(st.get("thirst", 100.0)) - t_drain)

	# Fatigue grows gently over time
	var f_gain: float = 0.09 * float(mod["fatigue_rate"]) * dt
	st["fatigue"] = minf(100.0, float(st.get("fatigue", 0.0)) + f_gain)

	# Body temperature reacts smoothly to biome, time, weather, armor, campfire & shelter
	var target_temp: float = 36.6
	var tx: int = int(floor(global_position.x / float(GameConstants.TILE_SIZE)))
	var ty: int = int(floor(global_position.y / float(GameConstants.TILE_SIZE)))
	var biome: int = _world.gen.get_biome(tx, ty)
	if biome == GameConstants.Biome.SNOW: target_temp -= 3.8
	elif biome == GameConstants.Biome.MOUNTAIN: target_temp -= 1.8
	elif biome == GameConstants.Biome.SWAMP: target_temp -= 0.7
	elif biome == GameConstants.Biome.WASTELAND: target_temp += 0.8
	if _world.is_night(): target_temp -= 1.6
	if GameState.weather == GameConstants.Weather.RAIN or GameState.weather == GameConstants.Weather.STORM:
		target_temp -= 1.1
	elif GameState.weather == GameConstants.Weather.SNOW:
		target_temp -= 2.0

	var armor_id: String = str(GameState.equipment.get("armor", ""))
	if armor_id != "":
		var adef: Dictionary = GameData.get_item(armor_id)
		var warmth: float = float(adef.get("warmth", 0.0))
		if target_temp < 36.6:
			target_temp = minf(36.6, target_temp + warmth * 0.45)

	if _world.is_near_campfire(global_position) or str(GameState.equipment.get("tool", "")) == "torch":
		target_temp = maxf(target_temp, 36.6)
	if _world.is_sheltered(global_position):
		target_temp = lerpf(target_temp, 36.6, 0.65)

	st["temp"] = lerpf(float(st.get("temp", 36.6)), target_temp, clampf(dt * 0.14, 0.0, 1.0))

	# Stamina regeneration
	var stam_regen: float = 16.0
	if float(st["hunger"]) < 20.0: stam_regen *= 0.55
	if float(st["thirst"]) < 20.0: stam_regen *= 0.55
	if float(st["fatigue"]) > 80.0: stam_regen *= 0.65
	st["stamina"] = minf(float(st.get("max_stamina", 100.0)), float(st.get("stamina", 100.0)) + stam_regen * dt)

	# Status effects: poison & bleeding
	var poison_t: float = float(st.get("poison", 0.0))
	if poison_t > 0.0:
		st["poison"] = maxf(0.0, poison_t - dt)
		_apply_env_dmg(2.2 * dt, "poison")
	var bleed_t: float = float(st.get("bleed", 0.0))
	if bleed_t > 0.0:
		st["bleed"] = maxf(0.0, bleed_t - dt)
		_apply_env_dmg(1.8 * dt, "bleed")

	# Critical needs damage (gentle & fair)
	if float(st["hunger"]) <= 0.1:
		_apply_env_dmg(1.5 * dt, "hunger")
	if float(st["thirst"]) <= 0.1:
		_apply_env_dmg(1.8 * dt, "thirst")
	if float(st["temp"]) < 33.8:
		_apply_env_dmg(1.4 * dt, "cold")

	# Natural slow heal when well-fed & warm
	if float(st["hunger"]) > 65.0 and float(st["thirst"]) > 65.0 and float(st["temp"]) > 35.5 and poison_t <= 0.0:
		st["hp"] = minf(float(st.get("max_hp", 100.0)), float(st.get("hp", 100.0)) + 1.0 * dt)

	GameState.stats_changed.emit()

func _apply_env_dmg(amount: float, cause: String) -> void:
	var st: Dictionary = GameState.player_stats
	st["hp"] = float(st.get("hp", 100.0)) - amount
	if float(st["hp"]) <= 0.0:
		st["hp"] = 0.0
		_world.on_player_died(cause)

func perform_attack(is_heavy: bool = false) -> void:
	if _attack_cd > 0.0 or _dodge_timer > 0.0:
		return
	var w_id: String = str(GameState.equipment.get("weapon", ""))
	var w_def: Dictionary = GameData.get_item(w_id) if w_id != "" else {}
	var w_type: String = str(w_def.get("weapon_type", "melee"))
	var base_dmg: float = float(w_def.get("dmg", 8.0))
	var w_range: float = float(w_def.get("range", 34.0))
	var stam_cost: float = float(w_def.get("stam_cost", 10.0)) * (1.7 if is_heavy else 1.0)
	if float(GameState.player_stats.get("stamina", 0.0)) < stam_cost:
		GameState.toast("Мало выносливости" if GameState.lang == "ru" else "Low stamina", Color(1.0, 0.7, 0.4))
		return

	GameState.player_stats["stamina"] = float(GameState.player_stats["stamina"]) - stam_cost
	_attack_cd = 0.52 if is_heavy else 0.34
	_swing_timer = 0.2

	var skill_key: String = "ranged" if (w_type == "ranged" or w_type == "magic") else "melee"
	var dmg_mult: float = (1.65 if is_heavy else 1.0) * (1.0 + float(GameState.skills.get(skill_key, 0)) * 0.06)
	var crit_chance: float = 0.1 + (0.2 if GameState.unlocked_perks.has("heavy_strike") else 0.0)
	if GameState.unlocked_perks.has("heavy_strike"):
		dmg_mult *= 1.2
	var is_crit: bool = randf() < crit_chance
	var final_dmg: float = base_dmg * dmg_mult * (1.65 if is_crit else 1.0)

	if w_type == "ranged" or w_type == "magic":
		var pcol: Color = Color("#5ce8ff") if w_type == "magic" else Color("#ffe6a3")
		var spd: float = 215.0 if w_type == "ranged" else 190.0
		_world.spawn_projectile(global_position + facing_dir * 8.0, facing_dir, spd, final_dmg, true, pcol)
		SoundManager.play_sfx("magic" if w_type == "magic" else "bow", 0.08)
		GameState.add_skill_xp("ranged", 1)
	else:
		SoundManager.play_sfx("attack", 0.08)
		var hits: int = _world.melee_strike(global_position, facing_dir, w_range, final_dmg, is_crit)
		if hits > 0:
			GameState.add_skill_xp("melee", hits)
	if w_id != "":
		GameState.damage_equipped_durability("weapon", 1)
	GameState.stats_changed.emit()

func perform_dodge() -> void:
	if _dodge_cd > 0.0 or _dodge_timer > 0.0:
		return
	var cost: float = 16.0 if GameState.unlocked_perks.has("swift_step") else 22.0
	if float(GameState.player_stats.get("stamina", 0.0)) < cost:
		return
	GameState.player_stats["stamina"] = float(GameState.player_stats["stamina"]) - cost
	_dodge_dir = move_input.normalized() if move_input.length() > 0.1 else facing_dir
	_dodge_timer = 0.2
	_dodge_cd = 0.65
	_invuln_timer = 0.3
	SoundManager.play_sfx("dodge", 0.1)
	GameState.stats_changed.emit()

func take_damage(raw_dmg: float, poison: bool = false, bleed: bool = false) -> void:
	if _invuln_timer > 0.0 or _world.is_dead:
		return
	var armor_id: String = str(GameState.equipment.get("armor", ""))
	var armor_val: float = float(GameData.get_item(armor_id).get("armor", 0.0)) if armor_id != "" else 0.0
	var dmg: float = maxf(2.0, raw_dmg - armor_val * 0.45)
	if is_blocking:
		dmg *= 0.35
	GameState.player_stats["hp"] = maxf(0.0, float(GameState.player_stats.get("hp", 100.0)) - dmg)
	if poison:
		GameState.player_stats["poison"] = 8.0
	if bleed:
		GameState.player_stats["bleed"] = 6.0
	_hurt_flash = 0.2
	_invuln_timer = 0.35
	SoundManager.play_sfx("hurt", 0.08)
	if bool(GameState.settings.get("vibration", true)):
		Input.vibrate_handheld(45)
	_world.spawn_floating_text(global_position + Vector2(0, -18), "-%d" % int(dmg), Color("#ff6666"))
	GameState.stats_changed.emit()
	if float(GameState.player_stats["hp"]) <= 0.0:
		_world.on_player_died("combat")

func _refresh_appearance() -> void:
	if _sprite != null:
		_sprite.texture = SkinSpriteBuilder.get_skin_frame(GameState.selected_skin, "death" if _is_dead_pose else "idle")
	if _aura_fx != null:
		_aura_fx.set_effect(GameState.selected_effect, GameState.effect_enabled)

func set_dead_pose(dead: bool) -> void:
	_is_dead_pose = dead
	_refresh_appearance()

func _draw() -> void:
	if _swing_timer > 0.0:
		var ang: float = facing_dir.angle()
		draw_arc(facing_dir * 8.0, 22.0, ang - 0.9, ang + 0.9, 10, Color(1.0, 0.95, 0.72, 0.78), 3.0)
	if is_blocking:
		draw_arc(Vector2.ZERO, 14.0, facing_dir.angle() - 1.0, facing_dir.angle() + 1.0, 8, Color("#5ce8ff"), 2.5)
