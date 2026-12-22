extends Node

# Central persistent game state, save/load with atomic backup & version check,
# settings persistence, and localization helper.

signal inventory_changed
signal stats_changed
signal quests_changed
signal skills_changed
signal hotbar_changed
signal coins_changed
signal appearance_changed
signal village_changed
signal toast_requested(msg: String, color: Color)

const SAVE_DIR: String = "user://saves/"
const SETTINGS_PATH: String = "user://settings.json"

var active_slot: int = 0
var has_active_game: bool = false
var lang: String = "ru"

var settings: Dictionary = {
	"muted": false,
	"vol_music": 0.45,
	"vol_ambient": 0.4,
	"vol_sfx": 0.72,
	"vol_ui": 0.65,
	"joystick_scale": 1.0,
	"joystick_opacity": 0.75,
	"auto_pickup": true,
	"low_perf": false,
	"vibration": true,
	"lang": "ru",
}

# Current run data
var world_seed: int = 12345
var difficulty: int = GameConstants.Difficulty.NORMAL
var custom_diff: Dictionary = {}
var day_count: int = 1
var time_of_day: float = 0.28 # 0.0 midnight, 0.25 morning, 0.5 noon, 0.75 evening
var weather: int = GameConstants.Weather.CLEAR
var weather_timer: float = 65.0

var player_pos: Vector2 = Vector2.ZERO
var spawn_pos: Vector2 = Vector2.ZERO
var death_marker_pos: Vector2 = Vector2.ZERO
var has_death_marker: bool = false
var death_loot: Array = []

var player_stats: Dictionary = {}
var inventory: Array = [] # Array of {"id": String, "qty": int, "dur": int}
var equipment: Dictionary = {
	"weapon": "",
	"tool": "",
	"armor": "",
}
var hotbar: Array = ["", "", ""]
var bag_bonus_slots: int = 0
var bag_bonus_weight: float = 0.0

var skills: Dictionary = {
	"survival": 0,
	"gathering": 0,
	"building": 0,
	"melee": 0,
	"ranged": 0,
	"alchemy": 0,
}
var skill_points: int = 0
var unlocked_perks: Array = []
var unlocked_recipes: Array = []

var quests: Dictionary = {} # quest_id -> {"state": "active"/"done", "progress": int}
var collected_notes: Array = []
var defeated_bosses: Array = []
var tutorial_step: int = 0
var in_dungeon_id: String = ""
var overworld_return_pos: Vector2 = Vector2.ZERO
var play_time_sec: float = 0.0
var enemies_killed: int = 0
var items_crafted: int = 0
var structures_built: int = 0

# World mutations saved to disk
var harvested_nodes: Dictionary = {} # "tx,ty" -> respawn_time_sec
var placed_buildings: Array = [] # {"id": String, "tx": int, "ty": int, "hp": int, "max_hp": int, "rot": int, "chest": Array, "crop": Dictionary}
var ground_drops: Array = [] # {"id": String, "qty": int, "dur": int, "x": float, "y": float}
var explored_chunks: String = "" # Base64 encoded PackedByteArray (96x96 bits = 1152 bytes)

# === Major Update: Economy, Skins, VIP Effects, Village & NPCs ===
var coins: int = 120
var owned_skins: Array = ["traveler"]
var selected_skin: String = "traveler"
var selected_effect: String = "none"
var effect_enabled: bool = true
var special_offers_bought: Array = []
var shop_settings: Dictionary = {"preview_anim": "idle"}

var village_name: String = "Рассвет"
var village_food: int = 24
var village_materials: int = 16
var village_happiness: int = 75
var last_income_day: int = 1
var villagers: Array = []
var npc_relations: Dictionary = {} # npc_id -> int (0..100)
var npc_quests: Dictionary = {}    # npc_id -> {"state": "avail"/"active"/"done", "progress": int}
var active_village_event: Dictionary = {}
var village_raid_pending: bool = false

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	load_settings()
	lang = str(settings.get("lang", "ru"))

func t(key: String) -> String:
	return GameData.get_text(key, lang)

func toast(msg: String, color: Color = Color(1.0, 0.95, 0.78)) -> void:
	toast_requested.emit(msg, color)

func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in parsed.keys():
			settings[k] = parsed[k]
		lang = str(settings.get("lang", "ru"))

func save_settings() -> void:
	settings["lang"] = lang
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(settings, "\t"))
	f.close()

func new_game(slot: int, diff: int, seed_val: int = 0, custom: Dictionary = {}) -> void:
	active_slot = slot
	difficulty = diff
	custom_diff = custom.duplicate(true)
	world_seed = seed_val if seed_val != 0 else int(Time.get_unix_time_from_system()) % 999999 + 137
	day_count = 1
	time_of_day = 0.28 # Bright morning
	weather = GameConstants.Weather.CLEAR
	weather_timer = 75.0
	play_time_sec = 0.0
	enemies_killed = 0
	items_crafted = 0
	structures_built = 0
	in_dungeon_id = ""
	overworld_return_pos = Vector2.ZERO

	var cx: float = float(GameConstants.WORLD_W / 2) * float(GameConstants.TILE_SIZE) + 12.0
	var cy: float = float(GameConstants.WORLD_H / 2) * float(GameConstants.TILE_SIZE) + 12.0
	player_pos = Vector2(cx, cy)
	spawn_pos = player_pos
	has_death_marker = false
	death_loot.clear()

	player_stats = {
		"hp": 100.0,
		"max_hp": 100.0,
		"stamina": 100.0,
		"max_stamina": 100.0,
		"hunger": 100.0,
		"thirst": 100.0,
		"temp": 36.6,
		"fatigue": 0.0, # 0 rested, 100 exhausted
		"poison": 0.0,
		"bleed": 0.0,
		"level": 1,
		"xp": 0,
		"xp_next": 100,
	}

	inventory.clear()
	equipment = {"weapon": "", "tool": "", "armor": ""}
	hotbar = ["berries", "clean_water", ""]
	bag_bonus_slots = 0
	bag_bonus_weight = 0.0

	# Starter survival pouch so player feels equipped right away
	add_item("berries", 4)
	add_item("clean_water", 2)
	add_item("stick", 2)
	add_item("torch", 1)

	skills = {
		"survival": 0,
		"gathering": 0,
		"building": 0,
		"melee": 0,
		"ranged": 0,
		"alchemy": 0,
	}
	skill_points = 0
	unlocked_perks.clear()
	unlocked_recipes.clear()

	quests.clear()
	for qid in GameData.QUESTS.keys():
		var q: Dictionary = GameData.QUESTS[qid]
		if q.get("start_active", false):
			quests[qid] = {"state": "active", "progress": 0}
	collected_notes.clear()
	defeated_bosses.clear()
	tutorial_step = 0

	harvested_nodes.clear()
	placed_buildings.clear()
	ground_drops.clear()
	explored_chunks = ""

	# Reset Major Update state cleanly
	coins = 150
	owned_skins = ["traveler"]
	selected_skin = "traveler"
	selected_effect = "none"
	effect_enabled = true
	special_offers_bought.clear()
	shop_settings = {"preview_anim": "idle"}
	village_name = "Рассвет" if lang == "ru" else "Dawnrest"
	village_food = 25
	village_materials = 18
	village_happiness = 75
	last_income_day = 1
	villagers = [
		{"npc_id": "merchant", "name_ru": "Борис", "name_en": "Boris", "role": "merchant", "skill": 1, "happiness": 82, "workplace_idx": -1},
		{"npc_id": "guard", "name_ru": "Сокол", "name_en": "Falcon", "role": "guard", "skill": 1, "happiness": 80, "workplace_idx": -1},
	]
	npc_relations.clear()
	npc_quests.clear()
	for n in VillageCatalog.NPCS:
		npc_relations[str(n["id"])] = 10
		npc_quests[str(n["id"])] = {"state": "avail", "progress": 0}
	active_village_event = {}
	village_raid_pending = false

	has_active_game = true
	save_game(slot)

func get_max_slots() -> int:
	var perk_bonus: int = 4 if unlocked_perks.has("pack_mule") else 0
	return GameConstants.BASE_INVENTORY_SLOTS + bag_bonus_slots + perk_bonus

func get_max_weight() -> float:
	var perk_bonus: float = 12.0 if unlocked_perks.has("pack_mule") else 0.0
	return GameConstants.BASE_MAX_WEIGHT + bag_bonus_weight + perk_bonus

func get_inventory_weight() -> float:
	var total: float = 0.0
	for entry in inventory:
		var def: Dictionary = GameData.get_item(str(entry["id"]))
		total += float(def.get("weight", 0.1)) * float(entry["qty"])
	return total

func get_item_count(item_id: String) -> int:
	var total: int = 0
	for entry in inventory:
		if str(entry["id"]) == item_id:
			total += int(entry["qty"])
	return total

func has_items(reqs: Dictionary) -> bool:
	for k in reqs.keys():
		if get_item_count(str(k)) < int(reqs[k]):
			return false
	return true

func add_item(item_id: String, qty: int = 1, dur: int = -1) -> int:
	if qty <= 0:
		return 0
	var def: Dictionary = GameData.get_item(item_id)
	if def.is_empty():
		return qty
	var max_stack: int = int(def.get("stack", 1))
	var max_dur: int = int(def.get("durability", 0))
	var actual_dur: int = dur if dur >= 0 else max_dur
	var remaining: int = qty

	# Merge into existing stacks first
	if max_stack > 1:
		for entry in inventory:
			if str(entry["id"]) == item_id and int(entry["qty"]) < max_stack:
				var space: int = max_stack - int(entry["qty"])
				var put: int = mini(space, remaining)
				entry["qty"] = int(entry["qty"]) + put
				remaining -= put
				if remaining <= 0:
					inventory_changed.emit()
					return 0

	# Create new stacks
	var max_s: int = get_max_slots()
	while remaining > 0 and inventory.size() < max_s:
		var put: int = mini(max_stack, remaining)
		inventory.append({"id": item_id, "qty": put, "dur": actual_dur})
		remaining -= put

	inventory_changed.emit()
	return remaining

func remove_item(item_id: String, qty: int = 1) -> bool:
	if get_item_count(item_id) < qty:
		return false
	var need: int = qty
	for i in range(inventory.size() - 1, -1, -1):
		var entry: Dictionary = inventory[i]
		if str(entry["id"]) == item_id:
			var take: int = mini(need, int(entry["qty"]))
			entry["qty"] = int(entry["qty"]) - take
			need -= take
			if int(entry["qty"]) <= 0:
				inventory.remove_at(i)
			if need <= 0:
				break
	inventory_changed.emit()
	return true

func consume_dict(reqs: Dictionary) -> bool:
	if not has_items(reqs):
		return false
	for k in reqs.keys():
		remove_item(str(k), int(reqs[k]))
	return true

func damage_equipped_durability(slot_name: String, amount: int = 1) -> bool:
	var item_id: String = str(equipment.get(slot_name, ""))
	if item_id == "":
		return true
	var def: Dictionary = GameData.get_item(item_id)
	if int(def.get("durability", 0)) <= 0:
		return true
	for i in range(inventory.size()):
		if str(inventory[i]["id"]) == item_id:
			inventory[i]["dur"] = int(inventory[i].get("dur", 1)) - amount
			if int(inventory[i]["dur"]) <= 0:
				var broken_name: String = GameData.get_item_name(item_id, lang)
				inventory.remove_at(i)
				equipment[slot_name] = ""
				toast(t("tool_broken").format({"item": broken_name}), Color(1.0, 0.5, 0.45))
				inventory_changed.emit()
				return false
			inventory_changed.emit()
			return true
	equipment[slot_name] = ""
	return false

func sort_inventory() -> void:
	inventory.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da: Dictionary = GameData.get_item(str(a["id"]))
		var db: Dictionary = GameData.get_item(str(b["id"]))
		var ca: int = int(da.get("cat", 99))
		var cb: int = int(db.get("cat", 99))
		if ca != cb:
			return ca < cb
		return str(a["id"]) < str(b["id"])
	)
	inventory_changed.emit()

func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	var cur_xp: int = int(player_stats.get("xp", 0)) + amount
	var xp_next: int = int(player_stats.get("xp_next", 100))
	var lvl: int = int(player_stats.get("level", 1))
	var leveled: bool = false
	while cur_xp >= xp_next:
		cur_xp -= xp_next
		lvl += 1
		skill_points += 1
		xp_next = int(float(xp_next) * 1.32) + 25
		player_stats["max_hp"] = float(player_stats.get("max_hp", 100.0)) + 8.0
		player_stats["hp"] = float(player_stats["max_hp"])
		player_stats["max_stamina"] = float(player_stats.get("max_stamina", 100.0)) + 4.0
		player_stats["stamina"] = float(player_stats["max_stamina"])
		leveled = true
	player_stats["xp"] = cur_xp
	player_stats["xp_next"] = xp_next
	player_stats["level"] = lvl
	if leveled:
		SoundManager.play_sfx("level_up")
		toast(t("level_up_msg").format({"lvl": lvl}), Color(1.0, 0.9, 0.35))
		skills_changed.emit()
	stats_changed.emit()

func add_skill_xp(skill_id: String, points: int = 1) -> void:
	if not skills.has(skill_id):
		return
	var old_lvl: int = int(skills[skill_id])
	if old_lvl >= 10:
		return
	# Simple milestone advancement
	var key := "sx_" + skill_id
	var xp_val: int = int(player_stats.get(key, 0)) + points
	var req: int = 5 + old_lvl * 4
	if xp_val >= req:
		xp_val -= req
		skills[skill_id] = old_lvl + 1
		toast(t("skill_up_msg").format({"skill": t("skill_" + skill_id), "lvl": old_lvl + 1}), Color(0.55, 0.95, 1.0))
		skills_changed.emit()
	player_stats[key] = xp_val

func advance_quest(goal_type: String, target: String, amount: int = 1) -> void:
	var changed: bool = false
	for qid in quests.keys():
		var qs: Dictionary = quests[qid]
		if str(qs.get("state", "")) != "active":
			continue
		var qdef: Dictionary = GameData.QUESTS.get(qid, {})
		if str(qdef.get("goal_type", "")) != goal_type:
			continue
		var qt: String = str(qdef.get("target", ""))
		if qt != "*" and qt != target:
			continue
		var req: int = int(qdef.get("count", 1))
		var prog: int = mini(req, int(qs.get("progress", 0)) + amount)
		qs["progress"] = prog
		changed = true
		if prog >= req:
			complete_quest(qid)
	if changed:
		quests_changed.emit()

func complete_quest(qid: String) -> void:
	var qs: Dictionary = quests.get(qid, {})
	if str(qs.get("state", "")) == "done":
		return
	var qdef: Dictionary = GameData.QUESTS.get(qid, {})
	qs["state"] = "done"
	qs["progress"] = int(qdef.get("count", 1))
	quests[qid] = qs
	var reward_xp: int = int(qdef.get("xp", 40))
	add_xp(reward_xp)
	EconomyManager.add_coins(maxi(15, int(reward_xp * 0.7)), "Задание" if lang == "ru" else "Quest")
	var reward_items: Dictionary = qdef.get("reward_items", {})
	for k in reward_items.keys():
		var left: int = add_item(str(k), int(reward_items[k]))
		if left > 0:
			ground_drops.append({"id": str(k), "qty": left, "dur": -1, "x": player_pos.x, "y": player_pos.y})
	# Activate follow-up quests
	var unlocks: Array = qdef.get("unlocks", [])
	for uqid in unlocks:
		if not quests.has(uqid):
			quests[uqid] = {"state": "active", "progress": 0}
	SoundManager.play_sfx("quest_done")
	toast(t("quest_done_msg").format({"name": GameData.get_quest_title(qid, lang)}), Color(0.55, 1.0, 0.65))
	quests_changed.emit()

func get_save_path(slot: int) -> String:
	return SAVE_DIR + "slot_%d.json" % slot

func get_backup_path(slot: int) -> String:
	return SAVE_DIR + "slot_%d.bak" % slot

func get_slot_summary(slot: int) -> Dictionary:
	var path := get_save_path(slot)
	if not FileAccess.file_exists(path):
		path = get_backup_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var data: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	return {
		"slot": slot,
		"day": int(data.get("day_count", 1)),
		"level": int(data.get("player_stats", {}).get("level", 1)),
		"diff": int(data.get("difficulty", 1)),
		"play_time": float(data.get("play_time_sec", 0.0)),
		"saved_at": str(data.get("saved_at", "")),
	}

func save_game(slot: int = -1) -> bool:
	if not has_active_game:
		return false
	var s: int = slot if slot >= 0 else active_slot
	active_slot = s
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)

	var payload: Dictionary = {
		"version": GameConstants.SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"world_seed": world_seed,
		"difficulty": difficulty,
		"custom_diff": custom_diff,
		"day_count": day_count,
		"time_of_day": time_of_day,
		"weather": weather,
		"weather_timer": weather_timer,
		"play_time_sec": play_time_sec,
		"enemies_killed": enemies_killed,
		"items_crafted": items_crafted,
		"structures_built": structures_built,
		"player_pos": [player_pos.x, player_pos.y],
		"spawn_pos": [spawn_pos.x, spawn_pos.y],
		"has_death_marker": has_death_marker,
		"death_marker_pos": [death_marker_pos.x, death_marker_pos.y],
		"death_loot": death_loot,
		"player_stats": player_stats,
		"inventory": inventory,
		"equipment": equipment,
		"hotbar": hotbar,
		"bag_bonus_slots": bag_bonus_slots,
		"bag_bonus_weight": bag_bonus_weight,
		"skills": skills,
		"skill_points": skill_points,
		"unlocked_perks": unlocked_perks,
		"unlocked_recipes": unlocked_recipes,
		"quests": quests,
		"collected_notes": collected_notes,
		"defeated_bosses": defeated_bosses,
		"tutorial_step": tutorial_step,
		"in_dungeon_id": in_dungeon_id,
		"overworld_return_pos": [overworld_return_pos.x, overworld_return_pos.y],
		"harvested_nodes": harvested_nodes,
		"placed_buildings": placed_buildings,
		"ground_drops": ground_drops,
		"explored_chunks": explored_chunks,
		"coins": coins,
		"owned_skins": owned_skins,
		"selected_skin": selected_skin,
		"selected_effect": selected_effect,
		"effect_enabled": effect_enabled,
		"special_offers_bought": special_offers_bought,
		"shop_settings": shop_settings,
		"village_name": village_name,
		"village_food": village_food,
		"village_materials": village_materials,
		"village_happiness": village_happiness,
		"last_income_day": last_income_day,
		"villagers": villagers,
		"npc_relations": npc_relations,
		"npc_quests": npc_quests,
		"active_village_event": active_village_event,
		"village_raid_pending": village_raid_pending,
	}

	var json_str := JSON.stringify(payload)
	var tmp_path := SAVE_DIR + "slot_%d.tmp" % s
	var main_path := get_save_path(s)
	var bak_path := get_backup_path(s)

	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(json_str)
	f.flush()
	f.close()

	# Keep backup of previous valid save
	if FileAccess.file_exists(main_path):
		DirAccess.copy_absolute(main_path, bak_path)
	DirAccess.rename_absolute(tmp_path, main_path)
	return true

func load_game(slot: int) -> bool:
	var main_path := get_save_path(slot)
	var bak_path := get_backup_path(slot)
	var data: Dictionary = _read_json_dict(main_path)
	if data.is_empty():
		data = _read_json_dict(bak_path)
	if data.is_empty():
		return false
	if int(data.get("version", 0)) > GameConstants.SAVE_VERSION:
		return false

	active_slot = slot
	world_seed = int(data.get("world_seed", 12345))
	difficulty = int(data.get("difficulty", GameConstants.Difficulty.NORMAL))
	custom_diff = data.get("custom_diff", {})
	day_count = int(data.get("day_count", 1))
	time_of_day = float(data.get("time_of_day", 0.28))
	weather = int(data.get("weather", GameConstants.Weather.CLEAR))
	weather_timer = float(data.get("weather_timer", 60.0))
	play_time_sec = float(data.get("play_time_sec", 0.0))
	enemies_killed = int(data.get("enemies_killed", 0))
	items_crafted = int(data.get("items_crafted", 0))
	structures_built = int(data.get("structures_built", 0))

	var pp: Array = data.get("player_pos", [1152.0, 1152.0])
	player_pos = Vector2(float(pp[0]), float(pp[1]))
	var sp: Array = data.get("spawn_pos", [1152.0, 1152.0])
	spawn_pos = Vector2(float(sp[0]), float(sp[1]))
	has_death_marker = bool(data.get("has_death_marker", false))
	var dm: Array = data.get("death_marker_pos", [0.0, 0.0])
	death_marker_pos = Vector2(float(dm[0]), float(dm[1]))
	death_loot = data.get("death_loot", [])

	player_stats = data.get("player_stats", {})
	inventory = data.get("inventory", [])
	equipment = data.get("equipment", {"weapon": "", "tool": "", "armor": ""})
	hotbar = data.get("hotbar", ["", "", ""])
	bag_bonus_slots = int(data.get("bag_bonus_slots", 0))
	bag_bonus_weight = float(data.get("bag_bonus_weight", 0.0))
	skills = data.get("skills", {"survival": 0, "gathering": 0, "building": 0, "melee": 0, "ranged": 0, "alchemy": 0})
	skill_points = int(data.get("skill_points", 0))
	unlocked_perks = data.get("unlocked_perks", [])
	unlocked_recipes = data.get("unlocked_recipes", [])
	quests = data.get("quests", {})
	collected_notes = data.get("collected_notes", [])
	defeated_bosses = data.get("defeated_bosses", [])
	tutorial_step = int(data.get("tutorial_step", 0))
	in_dungeon_id = str(data.get("in_dungeon_id", ""))
	var rp: Array = data.get("overworld_return_pos", [1152.0, 1152.0])
	overworld_return_pos = Vector2(float(rp[0]), float(rp[1]))
	harvested_nodes = data.get("harvested_nodes", {})
	placed_buildings = data.get("placed_buildings", [])
	ground_drops = data.get("ground_drops", [])
	explored_chunks = str(data.get("explored_chunks", ""))

	# Backward-compatible migration defaults for v1 -> v2 saves!
	coins = clampi(int(data.get("coins", 150)), 0, GameConstants.MAX_COINS)
	owned_skins = data.get("owned_skins", ["traveler"])
	if not owned_skins.has("traveler"):
		owned_skins.append("traveler")
	selected_skin = str(data.get("selected_skin", "traveler"))
	selected_effect = str(data.get("selected_effect", "none"))
	effect_enabled = bool(data.get("effect_enabled", true))
	special_offers_bought = data.get("special_offers_bought", [])
	shop_settings = data.get("shop_settings", {"preview_anim": "idle"})
	village_name = str(data.get("village_name", "Рассвет" if lang == "ru" else "Dawnrest"))
	village_food = maxi(0, int(data.get("village_food", 25)))
	village_materials = maxi(0, int(data.get("village_materials", 18)))
	village_happiness = clampi(int(data.get("village_happiness", 75)), 10, 100)
	last_income_day = int(data.get("last_income_day", day_count))
	villagers = data.get("villagers", [])
	if villagers.is_empty():
		villagers = [
			{"npc_id": "merchant", "name_ru": "Борис", "name_en": "Boris", "role": "merchant", "skill": 1, "happiness": 82, "workplace_idx": -1},
			{"npc_id": "guard", "name_ru": "Сокол", "name_en": "Falcon", "role": "guard", "skill": 1, "happiness": 80, "workplace_idx": -1},
		]
	npc_relations = data.get("npc_relations", {})
	npc_quests = data.get("npc_quests", {})
	for n in VillageCatalog.NPCS:
		var nid: String = str(n["id"])
		if not npc_relations.has(nid): npc_relations[nid] = 10
		if not npc_quests.has(nid): npc_quests[nid] = {"state": "avail", "progress": 0}
	active_village_event = data.get("active_village_event", {})
	village_raid_pending = bool(data.get("village_raid_pending", false))
	# Ensure every placed building has a valid level field
	for b in placed_buildings:
		if not b.has("level"):
			b["level"] = 1

	has_active_game = true
	return true

func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	return {}
