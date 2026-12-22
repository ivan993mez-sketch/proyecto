class_name WorldGenerator
extends RefCounted

# Deterministic seeded multi-biome overworld + shrine dungeon arenas + fog-of-war.

var w: int = GameConstants.WORLD_W
var h: int = GameConstants.WORLD_H
var tiles: PackedByteArray = PackedByteArray()
var biomes: PackedByteArray = PackedByteArray()
var props: PackedInt32Array = PackedInt32Array()
var prop_meta: Dictionary = {} # "tx,ty" -> {"hp": int, "note_id": String, "shrine_id": String}
var explored: PackedByteArray = PackedByteArray() # 1 bit per tile (1152 bytes)

var npc_pos: Vector2 = Vector2.ZERO
var landmarks: Array = [] # {"id": String, "name_ru": String, "name_en": String, "tx": int, "ty": int, "color": Color}
var spawn_zones: Array = [] # {"tx": int, "ty": int, "biome": int}

func generate_overworld(seed_val: int) -> void:
	w = GameConstants.WORLD_W
	h = GameConstants.WORLD_H
	tiles.resize(w * h)
	biomes.resize(w * h)
	props.resize(w * h)
	props.fill(GameConstants.PropType.NONE)
	prop_meta.clear()
	landmarks.clear()
	spawn_zones.clear()

	explored.resize((w * h + 7) / 8)
	explored.fill(0)
	if GameState.explored_chunks != "":
		var raw: PackedByteArray = Marshalls.base64_to_raw(GameState.explored_chunks)
		if raw.size() == explored.size():
			explored = raw

	var n_elev := FastNoiseLite.new()
	n_elev.seed = seed_val
	n_elev.frequency = 0.045
	n_elev.noise_type = FastNoiseLite.TYPE_SIMPLEX

	var n_moist := FastNoiseLite.new()
	n_moist.seed = seed_val + 777
	n_moist.frequency = 0.055

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 42

	var cx: int = w / 2
	var cy: int = h / 2

	# 1. Assign biomes & base tiles
	for y in range(h):
		for x in range(w):
			var idx: int = y * w + x
			var dx: float = float(x - cx)
			var dy: float = float(y - cy)
			var dist: float = Vector2(dx, dy).length()
			var elev: float = n_elev.get_noise_2d(float(x), float(y))
			var moist: float = n_moist.get_noise_2d(float(x), float(y))

			# Outer ocean border
			if x < 3 or y < 3 or x >= w - 3 or y >= h - 3:
				biomes[idx] = GameConstants.Biome.FOREST
				tiles[idx] = GameConstants.Tile.DEEP_WATER
				continue
			if x < 5 or y < 5 or x >= w - 5 or y >= h - 5:
				biomes[idx] = GameConstants.Biome.FOREST
				tiles[idx] = GameConstants.Tile.WATER
				continue

			# Biome layout by region + gentle noise
			var b: int = GameConstants.Biome.FOREST
			if dist < 16.0:
				b = GameConstants.Biome.FOREST
			elif dx < -20.0 + elev * 8.0 and absf(dy) < 22.0:
				b = GameConstants.Biome.WASTELAND
			elif dy > 16.0 + moist * 6.0 and dx > -24.0:
				b = GameConstants.Biome.SWAMP
			elif dy < -14.0 + elev * 6.0 and dx < 4.0:
				b = GameConstants.Biome.MOUNTAIN
			elif dy < -12.0 + elev * 6.0 and dx >= 4.0:
				b = GameConstants.Biome.SNOW
			elif dx > 12.0 + moist * 6.0:
				b = GameConstants.Biome.MEADOW
			biomes[idx] = b

			# Rivers / ponds outside start clearing
			if dist > 11.0 and elev < -0.46:
				tiles[idx] = GameConstants.Tile.WATER
			elif dist > 11.0 and elev < -0.39 and b == GameConstants.Biome.FOREST:
				tiles[idx] = GameConstants.Tile.SAND
			else:
				match b:
					GameConstants.Biome.FOREST: tiles[idx] = GameConstants.Tile.GRASS
					GameConstants.Biome.MEADOW: tiles[idx] = GameConstants.Tile.MEADOW_GRASS
					GameConstants.Biome.SWAMP: tiles[idx] = GameConstants.Tile.SWAMP_MUD
					GameConstants.Biome.MOUNTAIN: tiles[idx] = GameConstants.Tile.MOUNTAIN_ROCK
					GameConstants.Biome.SNOW: tiles[idx] = GameConstants.Tile.SNOW
					GameConstants.Biome.WASTELAND: tiles[idx] = GameConstants.Tile.WASTELAND_DIRT
					_: tiles[idx] = GameConstants.Tile.GRASS

	# 2. Key landmark coordinates
	var camp_pt := Vector2i(cx + 15, cy + 1)
	var shrine_forest_pt := Vector2i(cx, cy - 25)
	var shrine_swamp_pt := Vector2i(cx + 2, cy + 28)
	var shrine_echo_pt := Vector2i(cx - 28, cy + 2)
	var mountain_pt := Vector2i(cx - 20, cy - 20)
	var snow_pt := Vector2i(cx + 22, cy - 22)

	# 3. Carve connected dirt roads & wood bridges
	_carve_road(Vector2i(cx, cy), camp_pt)
	_carve_road(Vector2i(cx, cy), shrine_forest_pt)
	_carve_road(Vector2i(cx, cy), shrine_swamp_pt)
	_carve_road(Vector2i(cx, cy), shrine_echo_pt)
	_carve_road(shrine_forest_pt, mountain_pt)
	_carve_road(camp_pt, snow_pt)

	# 4. Hand-balanced Starting Clearing
	_clear_area(cx, cy, 5, GameConstants.Tile.GRASS)
	_clear_area(cx, cy - 3, 2, GameConstants.Tile.RUIN_FLOOR)
	_set_prop(cx, cy - 4, GameConstants.PropType.ANCIENT_ARCH, 9999)
	_set_prop(cx - 4, cy - 1, GameConstants.PropType.WATER_SPRING, 9999)
	_set_prop(cx + 2, cy - 2, GameConstants.PropType.LORE_NOTE, 1, {"note_id": "note_1"})
	_set_prop(cx - 2, cy + 2, GameConstants.PropType.STICK_PICKUP, 1)
	_set_prop(cx + 2, cy + 2, GameConstants.PropType.STICK_PICKUP, 1)
	_set_prop(cx + 3, cy + 1, GameConstants.PropType.STICK_PICKUP, 1)
	_set_prop(cx - 3, cy + 3, GameConstants.PropType.STONE_PICKUP, 1)
	_set_prop(cx + 1, cy + 4, GameConstants.PropType.STONE_PICKUP, 1)
	_set_prop(cx + 4, cy - 2, GameConstants.PropType.BERRY_BUSH, 2)
	_set_prop(cx - 4, cy + 2, GameConstants.PropType.BERRY_BUSH, 2)
	_set_prop(cx + 3, cy + 3, GameConstants.PropType.FIBER_PLANT, 1)
	_set_prop(cx - 2, cy + 4, GameConstants.PropType.FIBER_PLANT, 1)
	_set_prop(cx + 5, cy, GameConstants.PropType.OAK_TREE, 4)
	_set_prop(cx - 5, cy - 2, GameConstants.PropType.OAK_TREE, 4)
	_set_prop(cx - 5, cy + 4, GameConstants.PropType.PINE_TREE, 4)

	# 5. Survivor Camp
	_clear_area(camp_pt.x, camp_pt.y, 4, GameConstants.Tile.DIRT_ROAD)
	npc_pos = Vector2(float(camp_pt.x) * GameConstants.TILE_SIZE + 12.0, float(camp_pt.y) * GameConstants.TILE_SIZE + 12.0)
	_set_prop(camp_pt.x + 2, camp_pt.y - 2, GameConstants.PropType.ANCIENT_PILLAR, 9999)
	_set_prop(camp_pt.x - 2, camp_pt.y + 2, GameConstants.PropType.BERRY_BUSH, 2)
	_set_prop(camp_pt.x + 3, camp_pt.y + 2, GameConstants.PropType.WATER_SPRING, 9999)

	# 6. Place 3 Shrine Dungeon Portals + Ruins pads
	_place_shrine(shrine_forest_pt, GameConstants.PropType.SHRINE_FOREST, "shrine_forest")
	_place_shrine(shrine_swamp_pt, GameConstants.PropType.SHRINE_SWAMP, "shrine_swamp")
	_place_shrine(shrine_echo_pt, GameConstants.PropType.SHRINE_ECHO, "shrine_echo")

	# 7. Remaining Lore Notes
	_set_prop(mountain_pt.x + 2, mountain_pt.y + 2, GameConstants.PropType.LORE_NOTE, 1, {"note_id": "note_2"})
	_set_prop(shrine_swamp_pt.x - 3, shrine_swamp_pt.y - 2, GameConstants.PropType.LORE_NOTE, 1, {"note_id": "note_3"})
	_set_prop(shrine_echo_pt.x + 3, shrine_echo_pt.y + 3, GameConstants.PropType.LORE_NOTE, 1, {"note_id": "note_4"})

	# 8. Populate props naturally by biome (never blocking roads, water, or landmarks!)
	for y in range(6, h - 6):
		for x in range(6, w - 6):
			var idx: int = y * w + x
			if props[idx] != GameConstants.PropType.NONE:
				continue
			var t: int = tiles[idx]
			if t == GameConstants.Tile.WATER or t == GameConstants.Tile.DEEP_WATER or t == GameConstants.Tile.DIRT_ROAD or t == GameConstants.Tile.WOOD_BRIDGE or t == GameConstants.Tile.RUIN_FLOOR:
				continue
			if Vector2(x - cx, y - cy).length() < 6.5:
				continue
			if Vector2(x - camp_pt.x, y - camp_pt.y).length() < 4.5:
				continue
			if Vector2(x - shrine_forest_pt.x, y - shrine_forest_pt.y).length() < 4.5:
				continue
			if Vector2(x - shrine_swamp_pt.x, y - shrine_swamp_pt.y).length() < 4.5:
				continue
			if Vector2(x - shrine_echo_pt.x, y - shrine_echo_pt.y).length() < 4.5:
				continue

			var b: int = biomes[idx]
			var r: float = rng.randf()
			match b:
				GameConstants.Biome.FOREST:
					if r < 0.095: _set_prop(x, y, GameConstants.PropType.OAK_TREE, 4)
					elif r < 0.145: _set_prop(x, y, GameConstants.PropType.PINE_TREE, 4)
					elif r < 0.175: _set_prop(x, y, GameConstants.PropType.BERRY_BUSH, 2)
					elif r < 0.195: _set_prop(x, y, GameConstants.PropType.STICK_PICKUP, 1)
					elif r < 0.212: _set_prop(x, y, GameConstants.PropType.STONE_PICKUP, 1)
					elif r < 0.23: _set_prop(x, y, GameConstants.PropType.FIBER_PLANT, 1)
					elif r < 0.245: _set_prop(x, y, GameConstants.PropType.MUSHROOM_PATCH, 1)
					elif r < 0.258: _set_prop(x, y, GameConstants.PropType.ROCK_NODE, 4)
					elif r < 0.268: _set_prop(x, y, GameConstants.PropType.HERB_PLANT, 1)
					elif r < 0.278: _set_prop(x, y, GameConstants.PropType.FLOWER_PATCH, 0)
					elif r < 0.285: _set_prop(x, y, GameConstants.PropType.STUMP, 2)
					elif r < 0.292: _set_prop(x, y, GameConstants.PropType.FALLEN_LOG, 2)
				GameConstants.Biome.MEADOW:
					if r < 0.03: _set_prop(x, y, GameConstants.PropType.OAK_TREE, 4)
					elif r < 0.075: _set_prop(x, y, GameConstants.PropType.BERRY_BUSH, 2)
					elif r < 0.115: _set_prop(x, y, GameConstants.PropType.FIBER_PLANT, 1)
					elif r < 0.15: _set_prop(x, y, GameConstants.PropType.HERB_PLANT, 1)
					elif r < 0.195: _set_prop(x, y, GameConstants.PropType.FLOWER_PATCH, 0)
					elif r < 0.215: _set_prop(x, y, GameConstants.PropType.STICK_PICKUP, 1)
					elif r < 0.228: _set_prop(x, y, GameConstants.PropType.CLAY_NODE, 3)
					elif r < 0.238: _set_prop(x, y, GameConstants.PropType.SAND_NODE, 3)
				GameConstants.Biome.SWAMP:
					if r < 0.08: _set_prop(x, y, GameConstants.PropType.SWAMP_TREE, 4)
					elif r < 0.125: _set_prop(x, y, GameConstants.PropType.MUSHROOM_PATCH, 1)
					elif r < 0.16: _set_prop(x, y, GameConstants.PropType.HERB_PLANT, 1)
					elif r < 0.185: _set_prop(x, y, GameConstants.PropType.CLAY_NODE, 3)
					elif r < 0.205: _set_prop(x, y, GameConstants.PropType.FIBER_PLANT, 1)
					elif r < 0.216: _set_prop(x, y, GameConstants.PropType.CRYSTAL_NODE, 5)
					elif r < 0.224: _set_prop(x, y, GameConstants.PropType.DEAD_TREE, 3)
				GameConstants.Biome.MOUNTAIN:
					if r < 0.085: _set_prop(x, y, GameConstants.PropType.ROCK_NODE, 4)
					elif r < 0.135: _set_prop(x, y, GameConstants.PropType.IRON_ORE, 5)
					elif r < 0.155: _set_prop(x, y, GameConstants.PropType.CLAY_NODE, 3)
					elif r < 0.175: _set_prop(x, y, GameConstants.PropType.STONE_PICKUP, 1)
					elif r < 0.192: _set_prop(x, y, GameConstants.PropType.PINE_TREE, 4)
					elif r < 0.204: _set_prop(x, y, GameConstants.PropType.CRYSTAL_NODE, 5)
				GameConstants.Biome.SNOW:
					if r < 0.095: _set_prop(x, y, GameConstants.PropType.SNOW_TREE, 4)
					elif r < 0.125: _set_prop(x, y, GameConstants.PropType.ROCK_NODE, 4)
					elif r < 0.145: _set_prop(x, y, GameConstants.PropType.IRON_ORE, 5)
					elif r < 0.162: _set_prop(x, y, GameConstants.PropType.CRYSTAL_NODE, 5)
					elif r < 0.175: _set_prop(x, y, GameConstants.PropType.BERRY_BUSH, 2)
				GameConstants.Biome.WASTELAND:
					if r < 0.045: _set_prop(x, y, GameConstants.PropType.DEAD_TREE, 3)
					elif r < 0.075: _set_prop(x, y, GameConstants.PropType.ROCK_NODE, 4)
					elif r < 0.10: _set_prop(x, y, GameConstants.PropType.CRYSTAL_NODE, 5)
					elif r < 0.115: _set_prop(x, y, GameConstants.PropType.IRON_ORE, 5)
					elif r < 0.128: _set_prop(x, y, GameConstants.PropType.ANCIENT_PILLAR, 9999)
					elif r < 0.14: _set_prop(x, y, GameConstants.PropType.SAND_NODE, 3)

			# Record sparse creature spawn anchors
			if (x % 10 == 0 and y % 10 == 0) and props[idx] == GameConstants.PropType.NONE:
				spawn_zones.append({"tx": x, "ty": y, "biome": b})

	# Register landmarks for world map
	landmarks = [
		{"id": "origin", "name_ru": "Древняя арка", "name_en": "Ancient Arch", "tx": cx, "ty": cy, "color": Color("#5ce8ff")},
		{"id": "camp", "name_ru": "Лагерь путника", "name_en": "Traveler Camp", "tx": camp_pt.x, "ty": camp_pt.y, "color": Color("#ffbd47")},
		{"id": "shrine_forest", "name_ru": "Святилище Рощи", "name_en": "Grove Shrine", "tx": shrine_forest_pt.x, "ty": shrine_forest_pt.y, "color": Color("#54f08c")},
		{"id": "shrine_swamp", "name_ru": "Затопленный Алтарь", "name_en": "Sunken Altar", "tx": shrine_swamp_pt.x, "ty": shrine_swamp_pt.y, "color": Color("#c270ff")},
		{"id": "shrine_echo", "name_ru": "Ядро Эха", "name_en": "Echo Core", "tx": shrine_echo_pt.x, "ty": shrine_echo_pt.y, "color": Color("#4be3ff")},
	]

	# Re-apply already harvested nodes
	for key in GameState.harvested_nodes.keys():
		var parts: PackedStringArray = str(key).split(",")
		if parts.size() == 2:
			var hx: int = int(parts[0])
			var hy: int = int(parts[1])
			if hx >= 0 and hy >= 0 and hx < w and hy < h:
				props[hy * w + hx] = GameConstants.PropType.NONE

func generate_dungeon(shrine_id: String) -> void:
	w = 24
	h = 24
	tiles.resize(w * h)
	biomes.resize(w * h)
	props.resize(w * h)
	props.fill(GameConstants.PropType.NONE)
	biomes.fill(GameConstants.Biome.DUNGEON)
	prop_meta.clear()
	spawn_zones.clear()
	landmarks.clear()

	for y in range(h):
		for x in range(w):
			var idx: int = y * w + x
			if x <= 1 or y <= 1 or x >= w - 2 or y >= h - 2:
				tiles[idx] = GameConstants.Tile.DUNGEON_WALL
			else:
				tiles[idx] = GameConstants.Tile.DUNGEON_FLOOR

	# Pillars for tactical boss cover
	for pt in [Vector2i(6, 7), Vector2i(17, 7), Vector2i(6, 16), Vector2i(17, 16)]:
		_set_prop(pt.x, pt.y, GameConstants.PropType.ANCIENT_PILLAR, 9999)

	# Crystal loot nodes along walls
	_set_prop(4, 12, GameConstants.PropType.CRYSTAL_NODE, 4)
	_set_prop(19, 12, GameConstants.PropType.CRYSTAL_NODE, 4)

	# Exit portal at bottom center
	_set_prop(12, 20, GameConstants.PropType.SHRINE_ECHO, 9999, {"shrine_id": "exit"})

func _place_shrine(pt: Vector2i, ptype: int, sid: String) -> void:
	_clear_area(pt.x, pt.y, 4, GameConstants.Tile.RUIN_FLOOR)
	_set_prop(pt.x, pt.y, ptype, 9999, {"shrine_id": sid})
	_set_prop(pt.x - 3, pt.y - 2, GameConstants.PropType.ANCIENT_PILLAR, 9999)
	_set_prop(pt.x + 3, pt.y - 2, GameConstants.PropType.ANCIENT_PILLAR, 9999)

func _clear_area(cx: int, cy: int, radius: int, fill_tile: int) -> void:
	for y in range(maxi(2, cy - radius), mini(h - 2, cy + radius + 1)):
		for x in range(maxi(2, cx - radius), mini(w - 2, cx + radius + 1)):
			if Vector2(x - cx, y - cy).length() <= float(radius) + 0.35:
				var idx: int = y * w + x
				tiles[idx] = fill_tile
				props[idx] = GameConstants.PropType.NONE

func _carve_road(a: Vector2i, b: Vector2i) -> void:
	var cur: Vector2 = Vector2(a)
	var target: Vector2 = Vector2(b)
	var steps: int = int(cur.distance_to(target) * 1.4) + 1
	for i in range(steps + 1):
		var t: float = float(i) / float(maxi(steps, 1))
		var p: Vector2 = cur.lerp(target, t)
		var px: int = int(round(p.x))
		var py: int = int(round(p.y))
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var tx: int = clampi(px + dx, 4, w - 5)
				var ty: int = clampi(py + dy, 4, h - 5)
				var idx: int = ty * w + tx
				if tiles[idx] == GameConstants.Tile.WATER or tiles[idx] == GameConstants.Tile.DEEP_WATER:
					tiles[idx] = GameConstants.Tile.WOOD_BRIDGE
				elif abs(dx) + abs(dy) <= 1:
					tiles[idx] = GameConstants.Tile.DIRT_ROAD
				props[idx] = GameConstants.PropType.NONE

func _set_prop(tx: int, ty: int, ptype: int, hp: int, extra: Dictionary = {}) -> void:
	if tx < 0 or ty < 0 or tx >= w or ty >= h:
		return
	props[ty * w + tx] = ptype
	var meta: Dictionary = {"hp": hp, "max_hp": hp}
	for k in extra.keys():
		meta[k] = extra[k]
	prop_meta["%d,%d" % [tx, ty]] = meta

func get_tile(tx: int, ty: int) -> int:
	if tx < 0 or ty < 0 or tx >= w or ty >= h:
		return GameConstants.Tile.DEEP_WATER
	return tiles[ty * w + tx]

func get_biome(tx: int, ty: int) -> int:
	if tx < 0 or ty < 0 or tx >= w or ty >= h:
		return GameConstants.Biome.FOREST
	return biomes[ty * w + tx]

func get_prop(tx: int, ty: int) -> int:
	if tx < 0 or ty < 0 or tx >= w or ty >= h:
		return GameConstants.PropType.NONE
	return props[ty * w + tx]

func set_prop(tx: int, ty: int, ptype: int) -> void:
	if tx >= 0 and ty >= 0 and tx < w and ty < h:
		props[ty * w + tx] = ptype

func is_water_tile(tx: int, ty: int) -> bool:
	var t: int = get_tile(tx, ty)
	return t == GameConstants.Tile.WATER or t == GameConstants.Tile.DEEP_WATER

func is_tile_solid(tx: int, ty: int) -> bool:
	var t: int = get_tile(tx, ty)
	if t == GameConstants.Tile.WATER or t == GameConstants.Tile.DEEP_WATER or t == GameConstants.Tile.DUNGEON_WALL:
		return true
	var p: int = get_prop(tx, ty)
	return p in [
		GameConstants.PropType.OAK_TREE,
		GameConstants.PropType.PINE_TREE,
		GameConstants.PropType.SNOW_TREE,
		GameConstants.PropType.SWAMP_TREE,
		GameConstants.PropType.DEAD_TREE,
		GameConstants.PropType.ROCK_NODE,
		GameConstants.PropType.IRON_ORE,
		GameConstants.PropType.CRYSTAL_NODE,
		GameConstants.PropType.ANCIENT_PILLAR,
		GameConstants.PropType.ANCIENT_ARCH,
		GameConstants.PropType.WATER_SPRING,
	]

func reveal_around(tx: int, ty: int, radius: int = 6) -> bool:
	if GameState.in_dungeon_id != "":
		return false
	var revealed_any: bool = false
	var r2: int = radius * radius
	for y in range(maxi(0, ty - radius), mini(h, ty + radius + 1)):
		for x in range(maxi(0, tx - radius), mini(w, tx + radius + 1)):
			var dx: int = x - tx
			var dy: int = y - ty
			if dx * dx + dy * dy <= r2:
				var idx: int = y * w + x
				var b_idx: int = idx >> 3
				var bit: int = 1 << (idx & 7)
				if (explored[b_idx] & bit) == 0:
					explored[b_idx] |= bit
					revealed_any = true
	return revealed_any

func is_explored(tx: int, ty: int) -> bool:
	if tx < 0 or ty < 0 or tx >= w or ty >= h:
		return false
	if GameState.in_dungeon_id != "":
		return true
	var idx: int = ty * w + tx
	var b_idx: int = idx >> 3
	if b_idx >= explored.size():
		return false
	return (explored[b_idx] & (1 << (idx & 7))) != 0

func save_explored_to_state() -> void:
	if GameState.in_dungeon_id == "" and explored.size() > 0:
		GameState.explored_chunks = Marshalls.raw_to_base64(explored)
