class_name GameEnemy
extends CharacterBody2D

enum AIState { IDLE, PATROL, CHASE, TELEGRAPH, ATTACK, FLEE, RETURN }

var enemy_id: String = "slime"
var hp: float = 40.0
var max_hp: float = 40.0
var dmg: float = 10.0
var move_speed: float = 40.0
var xp_reward: int = 20
var peaceful: bool = false
var is_boss: bool = false
var is_ranged: bool = false
var applies_poison: bool = false
var home_pos: Vector2 = Vector2.ZERO
var phase: int = 1

var _state: int = AIState.PATROL
var _state_timer: float = 1.5
var _attack_cd: float = 0.0
var _telegraph_timer: float = 0.0
var _flash_timer: float = 0.0
var _anim_timer: float = 0.0
var _anim_frame: int = 0
var _patrol_dir: Vector2 = Vector2.ZERO
var _knockback: Vector2 = Vector2.ZERO
var _world: Node = null

var _sprite: Sprite2D
var _shadow: Sprite2D

func setup(p_world: Node, e_id: String, pos: Vector2, diff_mod: Dictionary) -> void:
	_world = p_world
	enemy_id = e_id
	global_position = pos
	home_pos = pos
	var def: Dictionary = GameData.ENEMIES.get(e_id, GameData.ENEMIES["slime"])
	is_boss = bool(def.get("boss", false))
	peaceful = bool(def.get("peaceful", false))
	is_ranged = bool(def.get("ranged", false))
	applies_poison = bool(def.get("poison", false))
	var hp_mult: float = 1.0 if is_boss else float(diff_mod.get("enemy_hp", 1.0))
	var dmg_mult: float = float(diff_mod.get("enemy_dmg", 1.0))
	max_hp = float(def.get("hp", 40.0)) * hp_mult
	hp = max_hp
	dmg = float(def.get("dmg", 8.0)) * dmg_mult
	move_speed = float(def.get("speed", 40.0))
	xp_reward = int(def.get("xp", 20))

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 14.0 if is_boss else 8.0
	col.shape = shape
	add_child(col)

	_shadow = Sprite2D.new()
	_shadow.texture = SpriteFactory.shadow_tex
	_shadow.position = Vector2(0, 6)
	_shadow.scale = Vector2(1.8, 1.4) if is_boss else Vector2(0.95, 0.85)
	add_child(_shadow)

	_sprite = Sprite2D.new()
	_sprite.texture = SpriteFactory.get_enemy_tex(enemy_id, 0)
	_sprite.position = Vector2(0, -10 if is_boss else -4)
	add_child(_sprite)

func _physics_process(delta: float) -> void:
	if _world == null or _world.player == null:
		return
	var player: Node2D = _world.player
	var dist: float = global_position.distance_to(player.global_position)

	# Optimize CPU far from player (keep bosses alive in dungeons)
	if not is_boss and dist > 380.0:
		return

	_attack_cd = maxf(0.0, _attack_cd - delta)
	_flash_timer = maxf(0.0, _flash_timer - delta)
	_anim_timer += delta
	if _anim_timer >= 0.28:
		_anim_timer = 0.0
		_anim_frame = 1 - _anim_frame
		_sprite.texture = SpriteFactory.get_enemy_tex(enemy_id, _anim_frame)

	if _flash_timer > 0.0:
		_sprite.modulate = Color(1.0, 0.45, 0.45)
	elif _state == AIState.TELEGRAPH:
		_sprite.modulate = Color(1.0, 0.85, 0.35)
	else:
		_sprite.modulate = Color(1, 1, 1)

	# Nighttime makes non-boss monsters slightly more aggressive
	var is_night: bool = _world.is_night()
	var aggro_range: float = 210.0 if is_boss else (140.0 if is_night else 108.0)
	var attack_range: float = (135.0 if is_ranged else 34.0) if not is_boss else (145.0 if phase >= 2 and is_ranged else 42.0)

	# Multi-phase boss escalation at 50% HP
	if is_boss and phase == 1 and hp <= max_hp * 0.5:
		phase = 2
		move_speed *= 1.18
		_world.spawn_floating_text(global_position + Vector2(0, -28), "ФАЗА 2!" if GameState.lang == "ru" else "PHASE 2!", Color("#ff6e4a"))
		_world.spawn_boss_ring(global_position, Color("#ff6e4a"))

	var desired_vel := Vector2.ZERO
	if peaceful:
		if dist < 68.0:
			_state = AIState.FLEE
			desired_vel = (global_position - player.global_position).normalized() * move_speed
		else:
			_state = AIState.PATROL
			desired_vel = _do_patrol(delta)
	else:
		if _state == AIState.TELEGRAPH:
			_telegraph_timer -= delta
			desired_vel = Vector2.ZERO
			queue_redraw()
			if _telegraph_timer <= 0.0:
				_perform_attack(player)
				_state = AIState.CHASE
				_attack_cd = 1.25 if not is_boss else (0.95 if phase >= 2 else 1.25)
				queue_redraw()
		elif dist <= aggro_range and (is_boss or global_position.distance_to(home_pos) < 230.0):
			# Campfire slightly deters non-boss forest creatures
			if not is_boss and _world.is_near_campfire(global_position) and dist > 48.0:
				desired_vel = (global_position - player.global_position).normalized() * (move_speed * 0.65)
			elif dist <= attack_range and _attack_cd <= 0.0:
				_state = AIState.TELEGRAPH
				_telegraph_timer = 0.52 if is_boss else 0.4
				queue_redraw()
			else:
				_state = AIState.CHASE
				desired_vel = (player.global_position - global_position).normalized() * move_speed
		elif global_position.distance_to(home_pos) > 36.0 and not is_boss:
			_state = AIState.RETURN
			desired_vel = (home_pos - global_position).normalized() * (move_speed * 0.8)
		else:
			_state = AIState.PATROL
			desired_vel = _do_patrol(delta)

	_knockback = _knockback.move_toward(Vector2.ZERO, delta * 260.0)
	velocity = desired_vel + _knockback
	if absf(velocity.x) > 2.0:
		_sprite.flip_h = velocity.x < 0.0
	move_and_slide()
	if not is_boss:
		queue_redraw()

func _do_patrol(delta: float) -> Vector2:
	_state_timer -= delta
	if _state_timer <= 0.0:
		_state_timer = randf_range(1.4, 3.2)
		if randf() < 0.45:
			_patrol_dir = Vector2.ZERO
		else:
			var ang: float = randf() * TAU
			_patrol_dir = Vector2(cos(ang), sin(ang))
	return _patrol_dir * (move_speed * 0.42)

func _perform_attack(player: Node2D) -> void:
	var dir: Vector2 = (player.global_position - global_position).normalized()
	if is_boss and phase >= 2:
		# Phase 2 radial burst + direct attack!
		for i in range(6):
			var a: float = (TAU / 6.0) * float(i) + randf() * 0.2
			var pdir := Vector2(cos(a), sin(a))
			_world.spawn_projectile(global_position, pdir, 118.0, dmg * 0.72, false, Color("#ff6e6e") if not applies_poison else Color("#9eff6b"), applies_poison)
		SoundManager.play_sfx("magic", 0.08)
		return
	if is_ranged:
		var pcol: Color = Color("#9eff6b") if applies_poison else Color("#5ce8ff")
		_world.spawn_projectile(global_position, dir, 130.0, dmg, false, pcol, applies_poison)
		SoundManager.play_sfx("magic", 0.1)
	else:
		var reach: float = 48.0 if is_boss else 38.0
		if global_position.distance_to(player.global_position) <= reach:
			player.take_damage(dmg, applies_poison, not is_boss and randf() < 0.18)

func take_damage(amount: float, kb: Vector2, is_crit: bool) -> void:
	hp -= amount
	_flash_timer = 0.16
	_knockback = kb * (0.35 if is_boss else 1.0)
	SoundManager.play_sfx("hit", 0.1)
	var txt: String = "%d!" % int(amount) if is_crit else "%d" % int(amount)
	_world.spawn_floating_text(global_position + Vector2(0, -18), txt, Color("#ffe366") if is_crit else Color("#ffffff"))
	if hp <= 0.0:
		_die()

func _die() -> void:
	GameState.enemies_killed += 1
	GameState.add_xp(xp_reward)
	# Coin reward for monsters & bosses through unified EconomyManager
	var coin_reward: int = (120 if is_boss else clampi(int(xp_reward * 0.45), 4, 38))
	if not peaceful:
		EconomyManager.add_coins(coin_reward)
	# Advance NPC kill quests
	for n in VillageCatalog.NPCS:
		var nid: String = str(n["id"])
		var qs: Dictionary = GameState.npc_quests.get(nid, {})
		if str(qs.get("state", "")) == "active" and str(n.get("quest", {}).get("goal", "")) == "kill":
			qs["progress"] = int(qs.get("progress", 0)) + 1
			GameState.npc_quests[nid] = qs
	var def: Dictionary = GameData.ENEMIES.get(enemy_id, {})
	var loot: Dictionary = def.get("loot", {})
	for item_id in loot.keys():
		var qty: int = int(loot[item_id])
		_world.spawn_drop(str(item_id), qty, global_position + Vector2(randf_range(-10, 10), randf_range(-10, 10)))
	if is_boss:
		if not GameState.defeated_bosses.has(enemy_id):
			GameState.defeated_bosses.append(enemy_id)
		GameState.advance_quest("boss", enemy_id, 1)
		_world.on_boss_defeated(enemy_id, global_position)
	else:
		GameState.advance_quest("kill", enemy_id, 1)
	queue_free()

func _draw() -> void:
	# Clear telegraph circle before enemy strikes (fair combat!)
	if _state == AIState.TELEGRAPH:
		var r: float = 24.0 if is_boss else 14.0
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 16, Color(1.0, 0.3, 0.25, 0.85), 2.0)
	# Compact HP bar when damaged
	if hp < max_hp and not is_boss:
		var bw: float = 20.0
		var ratio: float = clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
		draw_rect(Rect2(-bw * 0.5, -20.0, bw, 3.0), Color(0.1, 0.1, 0.1, 0.8))
		draw_rect(Rect2(-bw * 0.5, -20.0, bw * ratio, 3.0), Color("#e84c4c"))
