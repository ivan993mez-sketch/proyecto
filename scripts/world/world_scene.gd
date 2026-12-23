class_name WorldScene
extends Node2D

# Main playable world controller for Echoes of the Forgotten World.
# Efficiently renders culled pixel-art tiles, Y-sorted props/buildings/drops,
# additive warm/cyan lighting, weather particles, enemies, farming, survival & saves.

signal request_main_menu

var gen: WorldGenerator = WorldGenerator.new()
var player: GamePlayer
var camera: Camera2D
var hud: Node # GameHUD

var is_paused: bool = false
var is_dead: bool = false
var build_mode: bool = false
var selected_build_id: String = "campfire"
var build_rot: int = 0
var active_chest_idx: int = -1
var death_cause: String = ""

var _collision_root: StaticBody2D
var _entity_root: Node2D
var _light_root: Node2D
var _proj_root: Node2D
var _fx_root: Node2D
var _day_modulate: CanvasModulate

var _npc_sprite: Sprite2D
var _village_npcs: Array = []
var _enemies: Array = []
var _turret_timer: float = 0.0
var _floating_texts: Array = []
var _rings: Array = []
var _particles: Array = [] # {"pos": Vector2, "vel": Vector2, "life": float, "col": Color, "size": float}
var _tile_cache_sprites: Dictionary = {} # "tx,ty" -> StaticBody2D col shapes managed cleanly

var _active_tile_col_shapes: Dictionary = {} # "tx,ty" -> CollisionShape2D
var _prop_sprites: Dictionary = {} # "tx,ty" -> Sprite2D
var _building_sprites: Dictionary = {} # idx -> Sprite2D
var _drop_sprites: Array = []
var _light_sprites: Dictionary = {} # key -> Sprite2D

var _autosave_timer: float = 0.0
var _spawn_timer: float = 2.0
var _farm_timer: float = 0.0
var _explore_timer: float = 0.0
var _col_refresh_tile := Vector2i(-999, -999)
var _storm_flash: float = 0.0
var _hud_refresh_timer: float = 0.0

var _context_info: Dictionary = {} # {"label": String, "type": String, ...}
var _active_boss: GameEnemy = null

func _ready() -> void:
	# Initialize layers
	_entity_root = Node2D.new()
	_entity_root.y_sort_enabled = true
	add_child(_entity_root)

	_collision_root = StaticBody2D.new()
	_collision_root.collision_layer = 1
	_collision_root.collision_mask = 0
	add_child(_collision_root)

	_proj_root = Node2D.new()
	add_child(_proj_root)

	_light_root = Node2D.new()
	add_child(_light_root)

	_fx_root = Node2D.new()
	add_child(_fx_root)

	_day_modulate = CanvasModulate.new()
	add_child(_day_modulate)

	# Generate map (overworld or saved dungeon)
	if GameState.in_dungeon_id != "":
		gen.generate_dungeon(GameState.in_dungeon_id)
	else:
		gen.generate_overworld(GameState.world_seed)

	# Spawn player
	player = GamePlayer.new()
	player.setup(self)
	player.global_position = GameState.player_pos
	_entity_root.add_child(player)

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	player.add_child(camera)

	# Setup HUD layer
	var hud_script: GDScript = load("res://scripts/ui/game_hud.gd")
	hud = hud_script.new()
	hud.setup(self)
	add_child(hud)

	_rebuild_dynamic_world()
	_update_camera_limits()
	gen.reveal_around(_player_tile().x, _player_tile().y, 7)
	gen.save_explored_to_state()
	_update_day_night(0.0)
	_update_weather_visuals(0.0)

	# Welcome / dungeon boss spawn
	if GameState.in_dungeon_id != "":
		_spawn_dungeon_boss(GameState.in_dungeon_id)
	else:
		_spawn_initial_creatures()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not is_dead and GameState.has_active_game:
			sync_and_save(false)

func _update_camera_limits() -> void:
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = gen.w * GameConstants.TILE_SIZE
	camera.limit_bottom = gen.h * GameConstants.TILE_SIZE

func _player_tile() -> Vector2i:
	return Vector2i(
		int(floor(player.global_position.x / float(GameConstants.TILE_SIZE))),
		int(floor(player.global_position.y / float(GameConstants.TILE_SIZE)))
	)

func _rebuild_dynamic_world() -> void:
	for s in _prop_sprites.values():
		if is_instance_valid(s): s.queue_free()
	_prop_sprites.clear()
	for s in _building_sprites.values():
		if is_instance_valid(s): s.queue_free()
	_building_sprites.clear()
	for s in _drop_sprites:
		if is_instance_valid(s): s.queue_free()
	_drop_sprites.clear()
	for s in _light_sprites.values():
		if is_instance_valid(s): s.queue_free()
	_light_sprites.clear()
	for c in _active_tile_col_shapes.values():
		if is_instance_valid(c): c.queue_free()
	_active_tile_col_shapes.clear()
	_col_refresh_tile = Vector2i(-999, -999)

	if _npc_sprite != null and is_instance_valid(_npc_sprite):
		_npc_sprite.queue_free()
		_npc_sprite = null

	if GameState.in_dungeon_id == "":
		_npc_sprite = Sprite2D.new()
		_npc_sprite.texture = SpriteFactory.npc_tex
		_npc_sprite.position = gen.npc_pos + Vector2(0, -6)
		_entity_root.add_child(_npc_sprite)
		_add_light("npc_camp", gen.npc_pos + Vector2(-18, 6), Color(1.0, 0.72, 0.35, 0.5), 1.6)
		# Decorative campfire sprite near survivor NPC
		var cf := Sprite2D.new()
		cf.texture = SpriteFactory.get_building_tex("campfire")
		cf.position = gen.npc_pos + Vector2(-18, 6)
		_entity_root.add_child(cf)
		_prop_sprites["npc_fire"] = cf

		# Re-create buildings
		for i in range(GameState.placed_buildings.size()):
			_spawn_building_visual(i)
		# Re-create drops
		for i in range(GameState.ground_drops.size()):
			_spawn_drop_visual(GameState.ground_drops[i])
		# Spawn living village NPCs!
		_spawn_village_npcs()

func _spawn_village_npcs() -> void:
	for n in _village_npcs:
		if is_instance_valid(n): n.queue_free()
	_village_npcs.clear()
	if GameState.in_dungeon_id != "":
		return
	for i in range(GameState.villagers.size()):
		var v: Dictionary = GameState.villagers[i]
		var nid: String = str(v.get("npc_id", "merchant"))
		var def: Dictionary = VillageCatalog.get_npc_def(nid)
		var off: Vector2 = def.get("home_off", Vector2(i - 2, 1))
		var home: Vector2 = gen.npc_pos + off * 22.0
		var npc := VillageNPC.new()
		npc.setup(self, nid, home, int(v.get("workplace_idx", -1)))
		_entity_root.add_child(npc)
		_village_npcs.append(npc)

func find_nearest_enemy(pos: Vector2, max_range: float) -> Node2D:
	var best: Node2D = null
	var best_d: float = max_range
	for e in _enemies:
		if is_instance_valid(e):
			var d: float = pos.distance_to(e.global_position)
			if d < best_d:
				best_d = d
				best = e
	return best

func _add_light(key: String, pos: Vector2, col: Color, sc: float) -> void:
	if _light_sprites.has(key) and is_instance_valid(_light_sprites[key]):
		_light_sprites[key].position = pos
		return
	var l := Sprite2D.new()
	l.texture = SpriteFactory.light_tex
	l.position = pos
	l.modulate = col
	l.scale = Vector2(sc, sc)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	l.material = mat
	_light_root.add_child(l)
	_light_sprites[key] = l

func _spawn_building_visual(idx: int) -> void:
	if idx < 0 or idx >= GameState.placed_buildings.size():
		return
	var b: Dictionary = GameState.placed_buildings[idx]
	var bid: String = str(b.get("id", "foundation"))
	var lv: int = clampi(int(b.get("level", 1)), 1, 3)
	var tx: int = int(b.get("tx", 0))
	var ty: int = int(b.get("ty", 0))
	var pos := Vector2(float(tx * GameConstants.TILE_SIZE) + 12.0, float(ty * GameConstants.TILE_SIZE) + 12.0)
	var sp := Sprite2D.new()
	if VillageCatalog.is_village_building(bid):
		sp.texture = SkinSpriteBuilder.get_building_tex(bid, lv)
		sp.position = pos + Vector2(0, -10.0)
	else:
		sp.texture = SpriteFactory.get_building_tex(bid)
		sp.position = pos
		if bool(GameData.BUILDINGS.get(bid, {}).get("solid", false)):
			sp.position.y -= 2.0
	if bid == "foundation" or bid == "farm_plot" or bid == "spike_trap":
		sp.z_index = -1
	_entity_root.add_child(sp)
	_building_sprites[idx] = sp
	var bdef: Dictionary = VillageCatalog.get_building_def(bid)
	if bool(bdef.get("light", false)):
		_add_light("b_%d" % idx, pos, Color(1.0, 0.72, 0.34, 0.58), 1.9 if bid in ["campfire", "tavern", "smithy"] else 1.35)

func _spawn_drop_visual(d: Dictionary) -> void:
	var sp := Sprite2D.new()
	sp.texture = SpriteFactory.get_item_tex(str(d.get("id", "stick")))
	sp.position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	sp.scale = Vector2(0.85, 0.85)
	_entity_root.add_child(sp)
	_drop_sprites.append(sp)

func _process(delta: float) -> void:
	if is_paused or is_dead:
		return

	GameState.play_time_sec += delta
	_update_day_night(delta)
	_update_weather_visuals(delta)
	_refresh_local_colliders_and_props()
	_update_drops(delta)
	_update_context_prompt()
	_update_fx(delta)

	_explore_timer += delta
	if _explore_timer >= 0.45:
		_explore_timer = 0.0
		var pt: Vector2i = _player_tile()
		if gen.reveal_around(pt.x, pt.y, 7):
			gen.save_explored_to_state()
		GameState.player_pos = player.global_position

	# Farm plots grow over time (faster during rain!)
	_farm_timer += delta
	if _farm_timer >= 3.0 and GameState.in_dungeon_id == "":
		_farm_timer = 0.0
		_tick_farms(3.0)

	# Creature spawning near player
	_spawn_timer -= delta
	if _spawn_timer <= 0.0 and GameState.in_dungeon_id == "":
		_spawn_timer = 6.5
		_maintain_creatures()

	# Defense Towers & Spike Traps
	_turret_timer += delta
	if _turret_timer >= 1.25 and GameState.in_dungeon_id == "":
		_turret_timer = 0.0
		_tick_village_defenses()

	# Pending Village Raid spawn!
	if GameState.village_raid_pending and GameState.in_dungeon_id == "":
		GameState.village_raid_pending = false
		spawn_village_raid()

	# Safe autosave every 45s
	_autosave_timer += delta
	if _autosave_timer >= 45.0:
		_autosave_timer = 0.0
		sync_and_save(false)

	# Refresh HUD labels gently
	_hud_refresh_timer += delta
	if _hud_refresh_timer >= 0.15:
		_hud_refresh_timer = 0.0
		if hud != null:
			hud.update_runtime(_context_info, _active_boss)

	queue_redraw()

func _update_day_night(delta: float) -> void:
	if GameState.in_dungeon_id != "":
		_day_modulate.color = Color(0.56, 0.62, 0.74)
		SoundManager.set_mood("combat")
		return
	GameState.time_of_day += delta / GameConstants.DAY_DURATION_SEC
	if GameState.time_of_day >= 1.0:
		GameState.time_of_day -= 1.0
		GameState.day_count += 1
		GameState.toast("%s %d" % [GameState.t("day"), GameState.day_count], Color("#ffe48c"))
		_tick_node_respawns()
		EconomyManager.process_new_day(GameState.day_count)
		_spawn_village_npcs()

	var t: float = GameState.time_of_day
	var c := Color(1, 1, 1)
	if t < 0.2: # Deep night
		c = Color(0.32, 0.37, 0.56)
	elif t < 0.3: # Sunrise
		var k: float = (t - 0.2) / 0.1
		c = Color(0.32, 0.37, 0.56).lerp(Color(1.0, 0.86, 0.72), k)
	elif t < 0.7: # Day
		c = Color(1.0, 0.99, 0.96)
	elif t < 0.82: # Sunset
		var k: float = (t - 0.7) / 0.12
		c = Color(1.0, 0.99, 0.96).lerp(Color(0.95, 0.62, 0.45), k)
	else: # Dusk -> night
		var k: float = (t - 0.82) / 0.18
		c = Color(0.95, 0.62, 0.45).lerp(Color(0.32, 0.37, 0.56), k)

	# Weather tint
	match GameState.weather:
		GameConstants.Weather.CLOUDY: c = c.lerp(Color(0.82, 0.86, 0.92), 0.35)
		GameConstants.Weather.RAIN: c = c.lerp(Color(0.65, 0.74, 0.88), 0.45)
		GameConstants.Weather.STORM: c = c.lerp(Color(0.48, 0.55, 0.72), 0.6)
		GameConstants.Weather.FOG: c = c.lerp(Color(0.86, 0.92, 0.94), 0.45)
		GameConstants.Weather.SNOW: c = c.lerp(Color(0.88, 0.95, 1.0), 0.35)

	if _storm_flash > 0.0:
		_storm_flash = maxf(0.0, _storm_flash - delta * 4.0)
		c = c.lerp(Color(1, 1, 1), _storm_flash)
	_day_modulate.color = c
	_light_root.visible = is_night() or GameState.in_dungeon_id != ""
	SoundManager.set_mood("night" if is_night() else "explore")

func is_night() -> bool:
	return GameState.time_of_day < 0.22 or GameState.time_of_day > 0.82

func _update_weather_visuals(delta: float) -> void:
	if GameState.in_dungeon_id != "":
		return
	GameState.weather_timer -= delta
	if GameState.weather_timer <= 0.0:
		GameState.weather_timer = randf_range(50.0, 95.0)
		var pt: Vector2i = _player_tile()
		var b: int = gen.get_biome(pt.x, pt.y)
		var roll: float = randf()
		if b == GameConstants.Biome.SNOW:
			GameState.weather = GameConstants.Weather.SNOW if roll < 0.6 else GameConstants.Weather.CLEAR
		elif b == GameConstants.Biome.SWAMP:
			GameState.weather = GameConstants.Weather.FOG if roll < 0.45 else (GameConstants.Weather.RAIN if roll < 0.78 else GameConstants.Weather.CLOUDY)
		else:
			if roll < 0.42: GameState.weather = GameConstants.Weather.CLEAR
			elif roll < 0.62: GameState.weather = GameConstants.Weather.CLOUDY
			elif roll < 0.78: GameState.weather = GameConstants.Weather.RAIN
			elif roll < 0.86: GameState.weather = GameConstants.Weather.STORM
			elif roll < 0.94: GameState.weather = GameConstants.Weather.FOG
			else: GameState.weather = GameConstants.Weather.WIND
		SoundManager.set_weather(GameState.weather)

	if GameState.weather == GameConstants.Weather.STORM and randf() < delta * 0.08:
		_storm_flash = 0.85
		SoundManager.play_sfx("thunder", 0.1)

	# Lightweight particle pool (respects low_perf mode!)
	var max_p: int = 18 if bool(GameState.settings.get("low_perf", false)) else 48
	if _particles.size() < max_p:
		var p_pos: Vector2 = player.global_position
		if GameState.weather == GameConstants.Weather.RAIN or GameState.weather == GameConstants.Weather.STORM:
			_particles.append({"pos": p_pos + Vector2(randf_range(-190, 220), randf_range(-330, 80)), "vel": Vector2(-55, 290), "life": 0.9, "col": Color(0.65, 0.85, 1.0, 0.55), "size": 2.0})
		elif GameState.weather == GameConstants.Weather.SNOW:
			_particles.append({"pos": p_pos + Vector2(randf_range(-190, 200), randf_range(-320, 60)), "vel": Vector2(randf_range(-18, 18), 46), "life": 2.6, "col": Color(0.95, 0.98, 1.0, 0.82), "size": 2.4})
		elif GameState.weather == GameConstants.Weather.WIND:
			_particles.append({"pos": p_pos + Vector2(randf_range(-200, 120), randf_range(-240, 240)), "vel": Vector2(115, randf_range(-18, 18)), "life": 1.6, "col": Color(0.75, 0.86, 0.52, 0.65), "size": 2.2})
		elif is_night() and randf() < 0.25:
			_particles.append({"pos": p_pos + Vector2(randf_range(-180, 180), randf_range(-240, 240)), "vel": Vector2(randf_range(-10, 10), randf_range(-10, 10)), "life": 2.2, "col": Color(0.95, 1.0, 0.45, 0.78), "size": 2.0})

	for i in range(_particles.size() - 1, -1, -1):
		var pt: Dictionary = _particles[i]
		pt["pos"] = pt["pos"] + pt["vel"] * delta
		pt["life"] = float(pt["life"]) - delta
		if float(pt["life"]) <= 0.0:
			_particles.remove_at(i)

func _refresh_local_colliders_and_props() -> void:
	var pt: Vector2i = _player_tile()
	if pt == _col_refresh_tile:
		return
	_col_refresh_tile = pt

	# Visible window around portrait viewport
	var rx: int = 10
	var ry: int = 15
	var minx: int = maxi(0, pt.x - rx)
	var maxx: int = mini(gen.w - 1, pt.x + rx)
	var miny: int = maxi(0, pt.y - ry)
	var maxy: int = mini(gen.h - 1, pt.y + ry)

	# Clear out-of-range prop sprites & colliders
	var remove_keys: Array = []
	for k in _prop_sprites.keys():
		if str(k) == "npc_fire": continue
		var parts: PackedStringArray = str(k).split(",")
		var tx: int = int(parts[0])
		var ty: int = int(parts[1])
		if tx < minx or tx > maxx or ty < miny or ty > maxy:
			if is_instance_valid(_prop_sprites[k]):
				_prop_sprites[k].queue_free()
			remove_keys.append(k)
	for k in remove_keys:
		_prop_sprites.erase(k)

	var col_rm: Array = []
	for k in _active_tile_col_shapes.keys():
		var parts: PackedStringArray = str(k).split(",")
		var tx: int = int(parts[0])
		var ty: int = int(parts[1])
		if abs(tx - pt.x) > 8 or abs(ty - pt.y) > 10:
			if is_instance_valid(_active_tile_col_shapes[k]):
				_active_tile_col_shapes[k].queue_free()
			col_rm.append(k)
	for k in col_rm:
		_active_tile_col_shapes.erase(k)

	# Spawn visible props + nearby colliders
	for y in range(miny, maxy + 1):
		for x in range(minx, maxx + 1):
			var key := "%d,%d" % [x, y]
			var ptype: int = gen.get_prop(x, y)
			if ptype != GameConstants.PropType.NONE and not _prop_sprites.has(key):
				var sp := Sprite2D.new()
				sp.texture = SpriteFactory.get_prop_tex(ptype)
				var px: float = float(x * GameConstants.TILE_SIZE) + 12.0
				var py: float = float(y * GameConstants.TILE_SIZE) + 12.0
				# Anchor tall trees & arches neatly at bottom base
				if ptype in [GameConstants.PropType.OAK_TREE, GameConstants.PropType.PINE_TREE, GameConstants.PropType.SNOW_TREE, GameConstants.PropType.SWAMP_TREE, GameConstants.PropType.DEAD_TREE]:
					py -= 10.0
				elif ptype == GameConstants.PropType.ANCIENT_ARCH or ptype in [GameConstants.PropType.SHRINE_FOREST, GameConstants.PropType.SHRINE_SWAMP, GameConstants.PropType.SHRINE_ECHO]:
					py -= 14.0
					if ptype == GameConstants.PropType.ANCIENT_ARCH:
						_add_light("arch", Vector2(px, py + 4), Color(0.3, 0.9, 1.0, 0.55), 2.1)
					else:
						_add_light("sh_" + key, Vector2(px, py + 4), Color(0.4, 0.95, 0.85, 0.6), 2.2)
				elif ptype == GameConstants.PropType.ANCIENT_PILLAR:
					py -= 10.0
				elif ptype == GameConstants.PropType.CRYSTAL_NODE:
					_add_light("cr_" + key, Vector2(px, py), Color(0.35, 0.92, 1.0, 0.35), 1.0)
				sp.position = Vector2(px, py)
				if ptype == GameConstants.PropType.FLOWER_PATCH:
					sp.z_index = -1
				_entity_root.add_child(sp)
				_prop_sprites[key] = sp

			if abs(x - pt.x) <= 7 and abs(y - pt.y) <= 9:
				if not _active_tile_col_shapes.has(key) and _is_pos_solid(x, y):
					var cs := CollisionShape2D.new()
					var rs := RectangleShape2D.new()
					rs.size = Vector2(float(GameConstants.TILE_SIZE) - 2.0, float(GameConstants.TILE_SIZE) - 2.0)
					cs.shape = rs
					cs.position = Vector2(float(x * GameConstants.TILE_SIZE) + 12.0, float(y * GameConstants.TILE_SIZE) + 12.0)
					_collision_root.add_child(cs)
					_active_tile_col_shapes[key] = cs

func _is_pos_solid(tx: int, ty: int) -> bool:
	if gen.is_tile_solid(tx, ty):
		return true
	if GameState.in_dungeon_id == "":
		for b in GameState.placed_buildings:
			if int(b["tx"]) == tx and int(b["ty"]) == ty:
				var bid: String = str(b["id"])
				return bool(VillageCatalog.get_building_def(bid).get("solid", false))
	return false

func _draw() -> void:
	if player == null:
		return
	var pt: Vector2i = _player_tile()
	var rx: int = 10
	var ry: int = 16
	var minx: int = maxi(0, pt.x - rx)
	var maxx: int = mini(gen.w - 1, pt.x + rx)
	var miny: int = maxi(0, pt.y - ry)
	var maxy: int = mini(gen.h - 1, pt.y + ry)
	var ts: float = float(GameConstants.TILE_SIZE)
	var water_frame: int = int(Time.get_ticks_msec() / 700) % 2

	for y in range(miny, maxy + 1):
		for x in range(minx, maxx + 1):
			var t_id: int = gen.get_tile(x, y)
			var variant: int = water_frame if t_id == GameConstants.Tile.WATER else ((x * 7 + y * 13) % 3)
			var tex: Texture2D = SpriteFactory.get_tile_tex(t_id, variant)
			draw_texture(tex, Vector2(float(x) * ts, float(y) * ts))

	# Draw crop states on farm plots
	if GameState.in_dungeon_id == "":
		for b in GameState.placed_buildings:
			if str(b.get("id", "")) == "farm_plot":
				var crop: Dictionary = b.get("crop", {})
				if not crop.is_empty():
					var p: Vector2 = Vector2(float(b["tx"]) * ts + 12.0, float(b["ty"]) * ts + 12.0)
					var stage: int = int(crop.get("stage", 0))
					var col: Color = Color("#6be06b") if stage < 2 else Color("#ff4757")
					draw_circle(p + Vector2(-4, 0), 2.5 + float(stage) * 0.8, col)
					draw_circle(p + Vector2(4, 2), 2.5 + float(stage) * 0.8, col)

	# Build Mode transparent placement preview
	if build_mode:
		var target_tile: Vector2i = _get_build_target_tile()
		var ok: bool = can_place_building(selected_build_id, target_tile)
		var parts: Array = get_build_preview_parts()
		for p in parts:
			var ptx: int = int(p.get("tx", target_tile.x))
			var pty: int = int(p.get("ty", target_tile.y))
			var rect := Rect2(Vector2(ptx, pty) * ts, Vector2(ts, ts))
			var fill := Color(0.2, 0.9, 0.4, 0.28) if ok else Color(1.0, 0.25, 0.25, 0.32)
			var border := Color(0.4, 1.0, 0.6, 0.9) if ok else Color(1.0, 0.35, 0.35, 0.9)
			draw_rect(rect, fill)
			draw_rect(rect, border, false, 1.5)
			var pid: String = str(p.get("id", "foundation"))
			var btex: Texture2D
			if VillageCatalog.is_village_building(pid):
				btex = SkinSpriteBuilder.get_building_tex(pid, 1)
			elif VillageCatalog.is_ready_home(pid):
				btex = SkinSpriteBuilder.get_building_tex("small_house", 1)
			else:
				btex = SpriteFactory.get_building_tex(pid)
			draw_texture(btex, rect.position, Color(1, 1, 1, 0.6))
		# anchor marker
		var a_rect := Rect2(Vector2(target_tile) * ts, Vector2(ts, ts))
		draw_rect(a_rect, Color(1, 1, 1, 0.0))
		draw_rect(a_rect, Color("#ffe082") if ok else Color("#ff7675"), false, 2.0)

	# Floating weather particles (rain streaks / snow / fireflies)
	for p in _particles:
		var pos: Vector2 = p["pos"]
		var col: Color = p["col"]
		var sz: float = float(p["size"])
		if GameState.weather == GameConstants.Weather.RAIN or GameState.weather == GameConstants.Weather.STORM:
			draw_line(pos, pos + Vector2(-3.0, 10.0), col, 1.2)
		else:
			draw_circle(pos, sz, col)

	# Shockwave rings (boss phase changes, harvest pops)
	for r in _rings:
		draw_arc(r["pos"], float(r["rad"]), 0.0, TAU, 24, r["col"], 2.5)

	# Floating combat/XP/pickup texts
	var font: Font = ThemeDB.fallback_font
	for ft in _floating_texts:
		var c: Color = ft["col"]
		c.a = clampf(float(ft["life"]) / 0.9, 0.0, 1.0)
		draw_string(font, ft["pos"], str(ft["txt"]), HORIZONTAL_ALIGNMENT_CENTER, -1, 11, c)

func _update_fx(delta: float) -> void:
	for i in range(_floating_texts.size() - 1, -1, -1):
		var ft: Dictionary = _floating_texts[i]
		ft["pos"] = ft["pos"] + Vector2(0, -24.0 * delta)
		ft["life"] = float(ft["life"]) - delta
		if float(ft["life"]) <= 0.0:
			_floating_texts.remove_at(i)
	for i in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		r["rad"] = float(r["rad"]) + 95.0 * delta
		var c: Color = r["col"]
		c.a -= delta * 1.8
		r["col"] = c
		if c.a <= 0.0:
			_rings.remove_at(i)

func spawn_floating_text(pos: Vector2, txt: String, col: Color = Color.WHITE) -> void:
	_floating_texts.append({"pos": pos, "txt": txt, "col": col, "life": 0.9})

func spawn_boss_ring(pos: Vector2, col: Color) -> void:
	_rings.append({"pos": pos, "rad": 8.0, "col": col})

func spawn_projectile(start: Vector2, dir: Vector2, spd: float, dmg: float, from_player: bool, col: Color, poison: bool = false) -> void:
	var p := GameProjectile.new()
	p.setup(self, start, dir, spd, dmg, from_player, col, poison)
	_proj_root.add_child(p)

func spawn_drop(item_id: String, qty: int, pos: Vector2, dur: int = -1) -> void:
	if GameState.in_dungeon_id != "":
		# In dungeon auto-add or keep ephemeral
		var left: int = GameState.add_item(item_id, qty, dur)
		if left <= 0:
			spawn_floating_text(pos, "+%d %s" % [qty, GameData.get_item_name(item_id, GameState.lang)], Color("#9effb8"))
			SoundManager.play_sfx("pickup")
			return
	var d: Dictionary = {"id": item_id, "qty": qty, "dur": dur, "x": pos.x, "y": pos.y}
	GameState.ground_drops.append(d)
	_spawn_drop_visual(d)

func _update_drops(delta: float) -> void:
	if not bool(GameState.settings.get("auto_pickup", true)):
		return
	for i in range(GameState.ground_drops.size() - 1, -1, -1):
		var d: Dictionary = GameState.ground_drops[i]
		var dp := Vector2(float(d["x"]), float(d["y"]))
		var dist: float = player.global_position.distance_to(dp)
		if dist < 44.0:
			dp = dp.move_toward(player.global_position, 140.0 * delta)
			d["x"] = dp.x
			d["y"] = dp.y
			if i < _drop_sprites.size() and is_instance_valid(_drop_sprites[i]):
				_drop_sprites[i].position = dp
		if dist < 16.0:
			var left: int = GameState.add_item(str(d["id"]), int(d["qty"]), int(d.get("dur", -1)))
			if left < int(d["qty"]):
				var picked: int = int(d["qty"]) - left
				SoundManager.play_sfx("pickup", 0.08)
				spawn_floating_text(player.global_position + Vector2(0, -18), "+%d %s" % [picked, GameData.get_item_name(str(d["id"]), GameState.lang)], Color("#9effb8"))
				GameState.advance_quest("gather", str(d["id"]), picked)
			if left <= 0:
				GameState.ground_drops.remove_at(i)
				if i < _drop_sprites.size() and is_instance_valid(_drop_sprites[i]):
					_drop_sprites[i].queue_free()
				_drop_sprites.remove_at(i)
			else:
				d["qty"] = left

func melee_strike(origin: Vector2, dir: Vector2, reach: float, dmg: float, is_crit: bool) -> int:
	var hits: int = 0
	for e in _enemies.duplicate():
		if not is_instance_valid(e):
			continue
		var diff: Vector2 = e.global_position - origin
		if diff.length() <= reach + (10.0 if e.is_boss else 4.0):
			if diff.length() < 12.0 or dir.dot(diff.normalized()) > 0.15:
				e.take_damage(dmg, diff.normalized() * 110.0, is_crit)
				hits += 1
	return hits

func check_projectile_hit_enemy(pos: Vector2, r: float) -> Node:
	for e in _enemies:
		if not is_instance_valid(e):
			continue
		if e.global_position.distance_to(pos) <= r + (10.0 if e.is_boss else 2.0):
			return e
	return null

func is_near_campfire(pos: Vector2) -> bool:
	if GameState.in_dungeon_id == "" and pos.distance_to(gen.npc_pos) < 88.0:
		return true
	for b in GameState.placed_buildings:
		var bid: String = str(b.get("id", ""))
		if bid == "campfire" or bid == "furnace" or bid == "torch":
			var bp := Vector2(float(b["tx"]) * GameConstants.TILE_SIZE + 12.0, float(b["ty"]) * GameConstants.TILE_SIZE + 12.0)
			if pos.distance_to(bp) < 86.0:
				return true
	return false

func is_sheltered(pos: Vector2) -> bool:
	var tx: int = int(floor(pos.x / float(GameConstants.TILE_SIZE)))
	var ty: int = int(floor(pos.y / float(GameConstants.TILE_SIZE)))
	for b in GameState.placed_buildings:
		var bid: String = str(b.get("id", ""))
		if bid == "foundation" or bid == "wood_wall" or bid == "stone_wall" or bid == "door":
			if abs(int(b["tx"]) - tx) <= 1 and abs(int(b["ty"]) - ty) <= 1:
				return true
	return false

func get_nearby_stations() -> Array:
	var res: Array = [""] # Hand craft always available
	if GameState.in_dungeon_id == "" and player.global_position.distance_to(gen.npc_pos) < 90.0:
		res.append("campfire")
	for b in GameState.placed_buildings:
		var bid: String = str(b.get("id", ""))
		var st: String = str(VillageCatalog.get_building_def(bid).get("station", ""))
		if st != "":
			var bp := Vector2(float(b["tx"]) * GameConstants.TILE_SIZE + 12.0, float(b["ty"]) * GameConstants.TILE_SIZE + 12.0)
			if player.global_position.distance_to(bp) < 82.0 and not res.has(st):
				res.append(st)
	return res

func _update_context_prompt() -> void:
	_context_info = {}
	var ppos: Vector2 = player.global_position
	var ru: bool = GameState.lang == "ru"

	# 1. Living Village NPCs nearby
	if GameState.in_dungeon_id == "":
		for n in _village_npcs:
			if is_instance_valid(n) and ppos.distance_to(n.global_position) < 34.0:
				_context_info = {"type": "village_npc", "npc_id": n.npc_id, "label": n.display_name}
				return
		if ppos.distance_to(gen.npc_pos) < 38.0:
			_context_info = {"type": "npc", "label": "Говорить" if ru else "Talk"}
			return

	# 2. Nearby building (chest, bed, farm_plot)
	if GameState.in_dungeon_id == "":
		for i in range(GameState.placed_buildings.size()):
			var b: Dictionary = GameState.placed_buildings[i]
			var bp := Vector2(float(b["tx"]) * GameConstants.TILE_SIZE + 12.0, float(b["ty"]) * GameConstants.TILE_SIZE + 12.0)
			if ppos.distance_to(bp) < 34.0:
				var bid: String = str(b["id"])
				if bid == "chest":
					_context_info = {"type": "chest", "idx": i, "label": "Сундук" if ru else "Chest"}
					return
				elif bid == "bed":
					_context_info = {"type": "bed", "idx": i, "label": "Спать" if ru else "Sleep"}
					return
				elif bid == "farm_plot":
					var crop: Dictionary = b.get("crop", {})
					if crop.is_empty():
						_context_info = {"type": "farm_plant", "idx": i, "label": "Посадить" if ru else "Plant"}
					elif int(crop.get("stage", 0)) >= 2:
						_context_info = {"type": "farm_harvest", "idx": i, "label": "Урожай" if ru else "Harvest"}
					else:
						_context_info = {"type": "farm_water", "idx": i, "label": "Полить" if ru else "Water"}
					return

	# 3. Nearby prop (gather, lore note, spring, shrine)
	var pt: Vector2i = _player_tile()
	var best_dist: float = 42.0
	var best_prop: int = GameConstants.PropType.NONE
	var best_txy := Vector2i.ZERO
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var tx: int = pt.x + dx
			var ty: int = pt.y + dy
			var ptype: int = gen.get_prop(tx, ty)
			if ptype == GameConstants.PropType.NONE or ptype == GameConstants.PropType.FLOWER_PATCH or ptype == GameConstants.PropType.ANCIENT_ARCH or ptype == GameConstants.PropType.ANCIENT_PILLAR:
				continue
			var wp := Vector2(float(tx * GameConstants.TILE_SIZE) + 12.0, float(ty * GameConstants.TILE_SIZE) + 12.0)
			var d: float = ppos.distance_to(wp)
			if d < best_dist:
				best_dist = d
				best_prop = ptype
				best_txy = Vector2i(tx, ty)

	if best_prop != GameConstants.PropType.NONE:
		var lbl: String = "Взять" if ru else "Gather"
		if best_prop in [GameConstants.PropType.OAK_TREE, GameConstants.PropType.PINE_TREE, GameConstants.PropType.SNOW_TREE, GameConstants.PropType.SWAMP_TREE, GameConstants.PropType.DEAD_TREE]:
			lbl = "Рубить" if ru else "Chop"
		elif best_prop in [GameConstants.PropType.ROCK_NODE, GameConstants.PropType.IRON_ORE, GameConstants.PropType.CRYSTAL_NODE, GameConstants.PropType.CLAY_NODE, GameConstants.PropType.SAND_NODE]:
			lbl = "Добыть" if ru else "Mine"
		elif best_prop == GameConstants.PropType.WATER_SPRING:
			lbl = "Пить" if ru else "Drink"
		elif best_prop == GameConstants.PropType.LORE_NOTE:
			lbl = "Читать" if ru else "Read"
		elif best_prop in [GameConstants.PropType.SHRINE_FOREST, GameConstants.PropType.SHRINE_SWAMP, GameConstants.PropType.SHRINE_ECHO]:
			lbl = "Выход" if GameState.in_dungeon_id != "" else ("Войти" if ru else "Enter")
		_context_info = {"type": "prop", "tx": best_txy.x, "ty": best_txy.y, "prop": best_prop, "label": lbl}
		return

	# 4. Water edge (Drink / Fishing!)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if gen.is_water_tile(pt.x + dx, pt.y + dy):
				var has_rod: bool = str(GameState.equipment.get("tool", "")) == "fishing_rod" or GameState.get_item_count("fishing_rod") > 0
				_context_info = {"type": "fish" if has_rod else "water", "label": ("Рыбалка" if ru else "Fish") if has_rod else ("Вода" if ru else "Water")}
				return

func perform_context_action() -> void:
	if _context_info.is_empty():
		return
	var ctype: String = str(_context_info.get("type", ""))
	var ru: bool = GameState.lang == "ru"
	match ctype:
		"village_npc":
			hud.open_village_npc_dialogue(str(_context_info.get("npc_id", "merchant")))
		"npc":
			GameState.advance_quest("talk", "survivor", 1)
			hud.open_npc_dialogue()
		"chest":
			active_chest_idx = int(_context_info.get("idx", -1))
			hud.open_panel("inventory", true)
		"bed":
			_sleep_rest()
		"farm_plant":
			var idx: int = int(_context_info.get("idx", -1))
			if GameState.remove_item("seeds", 1):
				GameState.placed_buildings[idx]["crop"] = {"stage": 0, "timer": 0.0, "watered": false}
				SoundManager.play_sfx("build")
				GameState.toast("Посажено!" if ru else "Planted!", Color("#9effb8"))
			else:
				GameState.toast("Нужны семена ягод" if ru else "Need berry seeds", Color("#ffbe76"))
		"farm_water":
			var idx: int = int(_context_info.get("idx", -1))
			GameState.placed_buildings[idx]["crop"]["watered"] = true
			SoundManager.play_sfx("splash")
			spawn_floating_text(player.global_position + Vector2(0, -18), "Полито" if ru else "Watered", Color("#6ccdff"))
		"farm_harvest":
			var idx: int = int(_context_info.get("idx", -1))
			GameState.placed_buildings[idx]["crop"] = {}
			spawn_drop("berries", 3, player.global_position)
			spawn_drop("seeds", 2, player.global_position + Vector2(6, 0))
			GameState.add_xp(14)
			SoundManager.play_sfx("pickup")
		"water":
			GameState.add_item("dirty_water", 1)
			GameState.player_stats["thirst"] = minf(100.0, float(GameState.player_stats.get("thirst", 100.0)) + 20.0)
			SoundManager.play_sfx("drink")
			GameState.toast("Набрана грязная вода" if ru else "Collected dirty water", Color("#80d4ff"))
		"fish":
			hud.start_fishing_minigame()
		"prop":
			_interact_prop(int(_context_info["tx"]), int(_context_info["ty"]), int(_context_info["prop"]))

func _sleep_rest() -> void:
	GameState.player_stats["fatigue"] = 0.0
	GameState.player_stats["hp"] = float(GameState.player_stats.get("max_hp", 100.0))
	GameState.player_stats["stamina"] = float(GameState.player_stats.get("max_stamina", 100.0))
	GameState.spawn_pos = player.global_position
	if is_night():
		GameState.time_of_day = 0.27
		GameState.day_count += 1
		_tick_node_respawns()
	SoundManager.play_sfx("quest_done")
	GameState.toast("Вы отдохнули. Точка возрождения обновлена!" if GameState.lang == "ru" else "Well rested! Respawn set.", Color("#ffe885"))
	sync_and_save(false)

func _interact_prop(tx: int, ty: int, ptype: int) -> void:
	var key := "%d,%d" % [tx, ty]
	var meta: Dictionary = gen.prop_meta.get(key, {"hp": 2})
	var pos := Vector2(float(tx * GameConstants.TILE_SIZE) + 12.0, float(ty * GameConstants.TILE_SIZE) + 12.0)

	if ptype == GameConstants.PropType.WATER_SPRING:
		GameState.player_stats["thirst"] = minf(100.0, float(GameState.player_stats.get("thirst", 100.0)) + 45.0)
		GameState.add_item("clean_water", 1)
		SoundManager.play_sfx("drink")
		spawn_floating_text(player.global_position + Vector2(0, -18), "+45 💧", Color("#6ccdff"))
		return
	if ptype == GameConstants.PropType.LORE_NOTE:
		var nid: String = str(meta.get("note_id", "note_1"))
		if not GameState.collected_notes.has(nid):
			GameState.collected_notes.append(nid)
			GameState.advance_quest("note", nid, 1)
			GameState.add_xp(30)
		_remove_prop(tx, ty, false)
		hud.open_lore_note(nid)
		return
	if ptype in [GameConstants.PropType.SHRINE_FOREST, GameConstants.PropType.SHRINE_SWAMP, GameConstants.PropType.SHRINE_ECHO]:
		var sid: String = str(meta.get("shrine_id", "shrine_forest"))
		if sid == "exit":
			_exit_dungeon()
		else:
			_enter_dungeon(sid)
		return

	# Tool power & sound
	var tool_id: String = str(GameState.equipment.get("tool", ""))
	var tdef: Dictionary = GameData.get_item(tool_id) if tool_id != "" else {}
	var ttype: String = str(tdef.get("tool_type", ""))
	var power: int = 1
	var is_tree: bool = ptype in [GameConstants.PropType.OAK_TREE, GameConstants.PropType.PINE_TREE, GameConstants.PropType.SNOW_TREE, GameConstants.PropType.SWAMP_TREE, GameConstants.PropType.DEAD_TREE]
	var is_rock: bool = ptype in [GameConstants.PropType.ROCK_NODE, GameConstants.PropType.IRON_ORE, GameConstants.PropType.CRYSTAL_NODE, GameConstants.PropType.CLAY_NODE, GameConstants.PropType.SAND_NODE]
	if is_tree and ttype == "axe":
		power = int(tdef.get("power", 2))
		GameState.damage_equipped_durability("tool", 1)
	elif is_rock and ttype == "pickaxe":
		power = int(tdef.get("power", 2))
		GameState.damage_equipped_durability("tool", 1)

	SoundManager.play_sfx("chop" if is_tree else ("mine" if is_rock else "pickup"), 0.08)
	meta["hp"] = int(meta.get("hp", 2)) - power
	gen.prop_meta[key] = meta

	if int(meta["hp"]) > 0:
		spawn_floating_text(pos + Vector2(0, -14), "-%d" % power, Color("#ffe366"))
		return

	# Grant resource loot + bonus skill/perk chance
	var gather_mult: float = float(GameConstants.get_difficulty_modifiers(GameState.difficulty, GameState.custom_diff).get("gather_mult", 1.0))
	var bonus: int = 1 if (GameState.unlocked_perks.has("keen_gatherer") and randf() < 0.25) else 0
	var drops: Dictionary = _get_prop_drops(ptype)
	for item_id in drops.keys():
		var qty: int = maxi(1, int(round(float(drops[item_id]) * gather_mult))) + bonus
		spawn_drop(str(item_id), qty, pos + Vector2(randf_range(-6, 6), randf_range(-6, 6)))
	GameState.add_xp(10 if (is_tree or is_rock) else 6)
	GameState.add_skill_xp("gathering", 1)
	_remove_prop(tx, ty, true)

func _get_prop_drops(ptype: int) -> Dictionary:
	match ptype:
		GameConstants.PropType.OAK_TREE, GameConstants.PropType.PINE_TREE, GameConstants.PropType.SNOW_TREE, GameConstants.PropType.SWAMP_TREE:
			return {"wood": 3, "stick": 1}
		GameConstants.PropType.DEAD_TREE, GameConstants.PropType.FALLEN_LOG, GameConstants.PropType.STUMP:
			return {"wood": 2, "stick": 2}
		GameConstants.PropType.BERRY_BUSH:
			return {"berries": 3, "seeds": 1}
		GameConstants.PropType.HERB_PLANT:
			return {"herb": 2}
		GameConstants.PropType.MUSHROOM_PATCH:
			return {"mushroom": 2}
		GameConstants.PropType.ROCK_NODE:
			return {"stone": 3}
		GameConstants.PropType.IRON_ORE:
			return {"iron_ore": 2, "stone": 1}
		GameConstants.PropType.CRYSTAL_NODE:
			return {"crystal": 2}
		GameConstants.PropType.CLAY_NODE:
			return {"clay": 3}
		GameConstants.PropType.SAND_NODE:
			return {"sand": 3}
		GameConstants.PropType.STICK_PICKUP:
			return {"stick": 2}
		GameConstants.PropType.STONE_PICKUP:
			return {"stone": 2}
		GameConstants.PropType.FIBER_PLANT:
			return {"fiber": 3}
		_:
			return {"stick": 1}

func _remove_prop(tx: int, ty: int, respawnable: bool) -> void:
	var key := "%d,%d" % [tx, ty]
	gen.set_prop(tx, ty, GameConstants.PropType.NONE)
	if _prop_sprites.has(key) and is_instance_valid(_prop_sprites[key]):
		_prop_sprites[key].queue_free()
	_prop_sprites.erase(key)
	if _active_tile_col_shapes.has(key) and is_instance_valid(_active_tile_col_shapes[key]):
		_active_tile_col_shapes[key].queue_free()
	_active_tile_col_shapes.erase(key)
	if respawnable and GameState.in_dungeon_id == "":
		GameState.harvested_nodes[key] = GameState.day_count + 2

func _tick_node_respawns() -> void:
	var rm: Array = []
	for k in GameState.harvested_nodes.keys():
		if GameState.day_count >= int(GameState.harvested_nodes[k]):
			rm.append(k)
	for k in rm:
		GameState.harvested_nodes.erase(k)

func _tick_farms(dt: float) -> void:
	var rain_boost: float = 2.2 if GameState.weather == GameConstants.Weather.RAIN else 1.0
	for b in GameState.placed_buildings:
		if str(b.get("id", "")) == "farm_plot":
			var crop: Dictionary = b.get("crop", {})
			if crop.is_empty(): continue
			var mult: float = (1.6 if bool(crop.get("watered", false)) else 0.7) * rain_boost
			crop["timer"] = float(crop.get("timer", 0.0)) + dt * mult
			if float(crop["timer"]) >= 45.0:
				crop["stage"] = 2
			elif float(crop["timer"]) >= 20.0:
				crop["stage"] = 1

# === Building Mode ===
func _get_build_target_tile() -> Vector2i:
	var pt: Vector2 = player.global_position + player.facing_dir * 26.0
	return Vector2i(int(floor(pt.x / float(GameConstants.TILE_SIZE))), int(floor(pt.y / float(GameConstants.TILE_SIZE))))

func get_build_preview_parts() -> Array:
	var tile: Vector2i = _get_build_target_tile()
	if VillageCatalog.is_ready_home(selected_build_id):
		var h: Dictionary = VillageCatalog.get_ready_home(selected_build_id)
		var parts: Array = h.get("parts", [])
		var out: Array = []
		for p in parts:
			out.append({
				"tx": tile.x + int(p.get("dx", 0)),
				"ty": tile.y + int(p.get("dy", 0)),
				"id": str(p.get("id", "foundation")),
			})
		return out
	return [{"tx": tile.x, "ty": tile.y, "id": selected_build_id}]

func can_place_building(bid: String, tile: Vector2i) -> bool:
	if GameState.in_dungeon_id != "":
		return false
	if tile.x < 4 or tile.y < 4 or tile.x >= gen.w - 4 or tile.y >= gen.h - 4:
		return false
	if VillageCatalog.is_ready_home(bid):
		return can_place_ready_home(bid, tile)
	return _can_place_single_building(bid, tile)

func _can_place_single_building(bid: String, tile: Vector2i, ignore_tiles: Dictionary = {}) -> bool:
	var k: String = "%d,%d" % [tile.x, tile.y]
	if ignore_tiles.has(k):
		# placing multiple parts: allow stacking furniture on a foundation from same blueprint
		pass
	if gen.is_tile_solid(tile.x, tile.y):
		return false
	for b in GameState.placed_buildings:
		if int(b["tx"]) == tile.x and int(b["ty"]) == tile.y:
			if str(b["id"]) == "foundation" and bid != "foundation":
				continue
			# allow a furniture part to land where a foundation part from same blueprint will be
			if ignore_tiles.has(k) and bid != "foundation" and str(b["id"]) != "foundation":
				return false
			if not ignore_tiles.has(k):
				return false
			# ignore_tiles case: occupied by existing building but we allow same-tile furniture over foundation below
			if str(b["id"]) == "foundation" and bid != "foundation":
				continue
			return false
	return true

func can_place_ready_home(home_id: String, anchor: Vector2i) -> bool:
	var h: Dictionary = VillageCatalog.get_ready_home(home_id)
	var parts: Array = h.get("parts", [])
	if parts.is_empty():
		return false
	var req: Dictionary = h.get("req", {})
	if not GameState.has_items(req):
		return false
	# collect foundation tiles from blueprint so furniture parts can share them
	var foundation_tiles: Dictionary = {}
	for p in parts:
		if str(p.get("id", "")) == "foundation":
			var tx: int = anchor.x + int(p.get("dx", 0))
			var ty: int = anchor.y + int(p.get("dy", 0))
			foundation_tiles["%d,%d" % [tx, ty]] = true
	for p in parts:
		var tx: int = anchor.x + int(p.get("dx", 0))
		var ty: int = anchor.y + int(p.get("dy", 0))
		var tile := Vector2i(tx, ty)
		if tile.x < 2 or tile.y < 2 or tile.x >= gen.w - 2 or tile.y >= gen.h - 2:
			return false
		if gen.is_tile_solid(tx, ty):
			return false
		# check against existing world buildings
		var blocked: bool = false
		for b in GameState.placed_buildings:
			if int(b["tx"]) == tx and int(b["ty"]) == ty:
				var existing: String = str(b.get("id", ""))
				var placing: String = str(p.get("id", ""))
				if existing == "foundation" and placing != "foundation":
					blocked = false
				elif foundation_tiles.has("%d,%d" % [tx, ty]) and placing != "foundation":
					# will be placed over our own foundation part in same blueprint
					blocked = false
				else:
					blocked = true
				break
		if blocked:
			return false
	# also ensure no duplicate non-foundation footprint inside own blueprint
	var seen: Dictionary = {}
	for p in parts:
		var tx: int = anchor.x + int(p.get("dx", 0))
		var ty: int = anchor.y + int(p.get("dy", 0))
		var k: String = "%d,%d" % [tx, ty]
		var pid: String = str(p.get("id", ""))
		if seen.has(k):
			var prev: String = str(seen[k])
			var ok_pair: bool = (prev == "foundation" and pid != "foundation") or (pid == "foundation" and prev != "foundation")
			if not ok_pair:
				return false
		seen[k] = pid
	return true

func try_place_building() -> void:
	var tile: Vector2i = _get_build_target_tile()
	if VillageCatalog.is_ready_home(selected_build_id):
		_place_ready_home(selected_build_id, tile)
		return
	if not can_place_building(selected_build_id, tile):
		SoundManager.play_ui_error()
		GameState.toast("Нельзя построить здесь" if GameState.lang == "ru" else "Cannot place here", Color("#ff7675"))
		return
	var bdef: Dictionary = VillageCatalog.get_building_def(selected_build_id)
	if not GameState.consume_dict(bdef.get("req", {})):
		return
	_place_single_building(selected_build_id, tile.x, tile.y)
	_col_refresh_tile = Vector2i(-999, -999)
	SoundManager.play_sfx("build")
	GameState.toast(str(bdef.get("name_" + GameState.lang, selected_build_id)), Color("#9effb8"))

func _place_single_building(bid: String, tx: int, ty: int) -> void:
	var bdef: Dictionary = VillageCatalog.get_building_def(bid)
	var max_hp: int = int(bdef.get("hp", 100))
	if GameState.unlocked_perks.has("master_builder"):
		max_hp = int(float(max_hp) * 1.4)
	var entry: Dictionary = {
		"id": bid,
		"tx": tx,
		"ty": ty,
		"hp": max_hp,
		"max_hp": max_hp,
		"level": 1,
		"rot": build_rot,
		"chest": [],
		"crop": {},
	}
	GameState.placed_buildings.append(entry)
	_spawn_building_visual(GameState.placed_buildings.size() - 1)
	GameState.structures_built += 1
	GameState.add_xp(18)
	GameState.add_skill_xp("building", 2)
	GameState.advance_quest("build", bid, 1)
	for n in VillageCatalog.NPCS:
		var nid: String = str(n["id"])
		var qs: Dictionary = GameState.npc_quests.get(nid, {})
		if str(qs.get("state", "")) == "active":
			var q: Dictionary = n.get("quest", {})
			if str(q.get("goal", "")) == "build" and (str(q.get("target", "")) == "*" or str(q.get("target", "")) == bid):
				qs["progress"] = int(qs.get("progress", 0)) + 1
				GameState.npc_quests[nid] = qs
	GameState.village_changed.emit()

func _place_ready_home(home_id: String, anchor: Vector2i) -> void:
	if not can_place_ready_home(home_id, anchor):
		SoundManager.play_ui_error()
		GameState.toast("Не хватает места или ресурсов" if GameState.lang == "ru" else "Not enough space or resources", Color("#ff7675"))
		return
	var h: Dictionary = VillageCatalog.get_ready_home(home_id)
	var req: Dictionary = h.get("req", {})
	if not GameState.consume_dict(req):
		SoundManager.play_ui_error()
		GameState.toast("Недостаточно ресурсов" if GameState.lang == "ru" else "Not enough resources", Color("#ff7675"))
		return
	var parts: Array = h.get("parts", [])
	# place foundations first so furniture can sit on them
	var ordered: Array = []
	for p in parts:
		if str(p.get("id", "")) == "foundation":
			ordered.append(p)
	for p in parts:
		if str(p.get("id", "")) != "foundation":
			ordered.append(p)
	for p in ordered:
		var tx: int = anchor.x + int(p.get("dx", 0))
		var ty: int = anchor.y + int(p.get("dy", 0))
		_place_single_building(str(p.get("id", "foundation")), tx, ty)
	_col_refresh_tile = Vector2i(-999, -999)
	SoundManager.play_sfx("build")
	var nm: String = str(h.get("name_" + GameState.lang, home_id))
	GameState.toast(("Построено: " if GameState.lang == "ru" else "Built: ") + nm, Color("#9effb8"))

func refresh_building_visuals() -> void:
	_rebuild_dynamic_world()

func _tick_village_defenses() -> void:
	for b in GameState.placed_buildings:
		var bid: String = str(b.get("id", ""))
		var bp := Vector2(float(b["tx"]) * 24.0 + 12.0, float(b["ty"]) * 24.0 + 12.0)
		var lv: int = int(b.get("level", 1))
		if bid == "defense_tower":
			var foe: Node2D = find_nearest_enemy(bp, 155.0 + float(lv) * 20.0)
			if foe != null:
				var dir: Vector2 = (foe.global_position - bp).normalized()
				spawn_projectile(bp + Vector2(0, -14), dir, 210.0, 14.0 + float(lv) * 8.0, true, Color("#ffae42"))
				SoundManager.play_sfx("bow", 0.08)
		elif bid == "spike_trap":
			for e in _enemies:
				if is_instance_valid(e) and e.global_position.distance_to(bp) < 20.0:
					e.take_damage(10.0 + float(lv) * 5.0, Vector2.ZERO, false)

func spawn_village_raid() -> void:
	var diff_mod: Dictionary = GameConstants.get_difficulty_modifiers(GameState.difficulty, GameState.custom_diff)
	for i in range(3):
		var ang: float = randf() * TAU
		var sp: Vector2 = gen.npc_pos + Vector2(cos(ang), sin(ang)) * 145.0
		var e := GameEnemy.new()
		e.setup(self, "wolf" if i < 2 else "golem", sp, diff_mod)
		_entity_root.add_child(e)
		_enemies.append(e)
	GameState.toast("Рейд монстров на деревню!" if GameState.lang == "ru" else "Monsters raiding the village!", Color("#ff6666"))

func try_dismantle_building() -> void:
	var tile: Vector2i = _get_build_target_tile()
	for i in range(GameState.placed_buildings.size() - 1, -1, -1):
		var b: Dictionary = GameState.placed_buildings[i]
		if int(b["tx"]) == tile.x and int(b["ty"]) == tile.y:
			var bdef: Dictionary = VillageCatalog.get_building_def(str(b["id"]))
			var req: Dictionary = bdef.get("req", {})
			for k in req.keys():
				var refund: int = maxi(1, int(floor(float(req[k]) * 0.5)))
				spawn_drop(str(k), refund, player.global_position)
			GameState.placed_buildings.remove_at(i)
			_rebuild_dynamic_world()
			SoundManager.play_sfx("chop")
			GameState.toast("Разобрано (50% возврат)" if GameState.lang == "ru" else "Dismantled (50% refund)", Color("#ffe885"))
			return

# === Dungeons & Bosses ===
func _enter_dungeon(shrine_id: String) -> void:
	sync_and_save(false)
	GameState.in_dungeon_id = shrine_id
	GameState.overworld_return_pos = player.global_position
	_clear_enemies()
	gen.generate_dungeon(shrine_id)
	player.global_position = Vector2(12.0 * 24.0 + 12.0, 18.0 * 24.0)
	_update_camera_limits()
	_rebuild_dynamic_world()
	_spawn_dungeon_boss(shrine_id)
	SoundManager.play_sfx("magic")

func _exit_dungeon() -> void:
	GameState.in_dungeon_id = ""
	_active_boss = null
	_clear_enemies()
	gen.generate_overworld(GameState.world_seed)
	player.global_position = GameState.overworld_return_pos + Vector2(0, 24.0)
	_update_camera_limits()
	_rebuild_dynamic_world()
	_spawn_initial_creatures()
	SoundManager.play_sfx("magic")

func _spawn_dungeon_boss(shrine_id: String) -> void:
	var boss_id: String = "boss_warden"
	if shrine_id == "shrine_swamp": boss_id = "boss_matriarch"
	elif shrine_id == "shrine_echo": boss_id = "boss_echo"
	if GameState.defeated_bosses.has(boss_id):
		GameState.toast("Святилище очищено" if GameState.lang == "ru" else "Shrine cleared", Color("#7dffaa"))
		return
	var diff_mod: Dictionary = GameConstants.get_difficulty_modifiers(GameState.difficulty, GameState.custom_diff)
	var b := GameEnemy.new()
	b.setup(self, boss_id, Vector2(12.0 * 24.0 + 12.0, 9.0 * 24.0), diff_mod)
	_entity_root.add_child(b)
	_enemies.append(b)
	_active_boss = b
	SoundManager.set_mood("combat")
	GameState.toast(GameData.get_enemy_name(boss_id, GameState.lang), Color("#ff8566"))

func on_boss_defeated(boss_id: String, pos: Vector2) -> void:
	_active_boss = null
	spawn_boss_ring(pos, Color("#5cf2ff"))
	SoundManager.play_sfx("level_up")
	GameState.toast("Победа! %s" % GameData.get_enemy_name(boss_id, GameState.lang), Color("#ffe466"))
	sync_and_save(false)

# === Creature Spawning ===
func _clear_enemies() -> void:
	for e in _enemies:
		if is_instance_valid(e): e.queue_free()
	_enemies.clear()

func _spawn_initial_creatures() -> void:
	_maintain_creatures()

func _maintain_creatures() -> void:
	for i in range(_enemies.size() - 1, -1, -1):
		if not is_instance_valid(_enemies[i]):
			_enemies.remove_at(i)
	var max_e: int = 8 if bool(GameState.settings.get("low_perf", false)) else 14
	if _enemies.size() >= max_e:
		return
	var pt: Vector2i = _player_tile()
	var diff_mod: Dictionary = GameConstants.get_difficulty_modifiers(GameState.difficulty, GameState.custom_diff)
	var attempts: int = 0
	while _enemies.size() < max_e and attempts < 8:
		attempts += 1
		var ang: float = randf() * TAU
		var dist: float = randf_range(7.0, 14.0)
		var tx: int = clampi(pt.x + int(cos(ang) * dist), 6, gen.w - 7)
		var ty: int = clampi(pt.y + int(sin(ang) * dist), 6, gen.h - 7)
		if gen.is_tile_solid(tx, ty):
			continue
		var wp := Vector2(float(tx * GameConstants.TILE_SIZE) + 12.0, float(ty * GameConstants.TILE_SIZE) + 12.0)
		if wp.distance_to(gen.npc_pos) < 110.0:
			continue
		# Safe starting clearing during Day 1
		var origin := Vector2(float(gen.w / 2) * 24.0, float(gen.h / 2) * 24.0)
		var biome: int = gen.get_biome(tx, ty)
		var eid: String = _pick_enemy_for_biome(biome, wp.distance_to(origin) < 190.0)
		var e := GameEnemy.new()
		e.setup(self, eid, wp, diff_mod)
		_entity_root.add_child(e)
		_enemies.append(e)

func _pick_enemy_for_biome(biome: int, near_start: bool) -> String:
	var r: float = randf()
	if near_start and not is_night():
		return "rabbit" if r < 0.55 else ("deer" if r < 0.8 else "slime")
	match biome:
		GameConstants.Biome.FOREST:
			if r < 0.25: return "rabbit"
			elif r < 0.42: return "deer"
			elif r < 0.72: return "slime"
			else: return "wolf"
		GameConstants.Biome.MEADOW:
			if r < 0.4: return "rabbit"
			elif r < 0.65: return "deer"
			else: return "beetle"
		GameConstants.Biome.SWAMP:
			return "spore" if r < 0.55 else "frog"
		GameConstants.Biome.MOUNTAIN:
			return "wolf" if r < 0.45 else "golem"
		GameConstants.Biome.SNOW:
			return "boar" if r < 0.7 else "wolf"
		GameConstants.Biome.WASTELAND:
			return "sentinel" if r < 0.65 else "golem"
		_:
			return "slime"

# === Death & Respawn ===
func on_player_died(cause: String) -> void:
	if is_dead:
		return
	is_dead = true
	player.set_dead_pose(true)
	death_cause = cause
	SoundManager.play_sfx("death")
	var ratio: float = float(GameConstants.get_difficulty_modifiers(GameState.difficulty, GameState.custom_diff).get("death_drop_ratio", 0.2))
	if ratio > 0.0:
		GameState.death_marker_pos = player.global_position
		GameState.has_death_marker = true
		GameState.death_loot.clear()
		for i in range(GameState.inventory.size() - 1, -1, -1):
			var entry: Dictionary = GameState.inventory[i]
			var cat: int = int(GameData.get_item(str(entry["id"])).get("cat", 0))
			# Keep gear & artifacts safe! Drop only partial resources
			if cat == GameConstants.ItemCategory.RESOURCE and randf() < ratio:
				GameState.death_loot.append(entry.duplicate())
				GameState.inventory.remove_at(i)
	hud.show_death_screen(cause)

func respawn_player() -> void:
	is_dead = false
	player.set_dead_pose(false)
	if GameState.in_dungeon_id != "":
		_exit_dungeon()
	player.global_position = GameState.spawn_pos
	GameState.player_stats["hp"] = float(GameState.player_stats.get("max_hp", 100.0)) * 0.8
	GameState.player_stats["stamina"] = float(GameState.player_stats.get("max_stamina", 100.0))
	GameState.player_stats["hunger"] = maxf(55.0, float(GameState.player_stats.get("hunger", 60.0)))
	GameState.player_stats["thirst"] = maxf(55.0, float(GameState.player_stats.get("thirst", 60.0)))
	GameState.player_stats["temp"] = 36.6
	GameState.player_stats["poison"] = 0.0
	GameState.player_stats["bleed"] = 0.0
	hud.hide_death_screen()
	sync_and_save(false)

func sync_and_save(notify: bool = true) -> void:
	GameState.player_pos = player.global_position
	gen.save_explored_to_state()
	var ok: bool = GameState.save_game()
	if notify and ok:
		GameState.toast(GameState.t("saved_ok"), Color("#7dffaa"))
