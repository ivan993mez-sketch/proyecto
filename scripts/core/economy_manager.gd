class_name EconomyManager
extends RefCounted

# Single unified economy controller for coins, shop purchases, skin unlocks,
# village daily income/upkeep, worker bonuses, and random village events.

const MAX_COINS: int = 999999999

static func add_coins(amount: int, reason: String = "") -> int:
	if amount <= 0:
		return GameState.coins
	var clamped_add: int = mini(amount, MAX_COINS - GameState.coins)
	GameState.coins = clampi(GameState.coins + clamped_add, 0, MAX_COINS)
	GameState.coins_changed.emit()
	if reason != "":
		GameState.toast("+%d 🪙 (%s)" % [clamped_add, reason], Color("#ffd95c"))
	return GameState.coins

static func spend_coins(amount: int) -> bool:
	if amount < 0 or GameState.coins < amount:
		return false
	GameState.coins = clampi(GameState.coins - amount, 0, MAX_COINS)
	GameState.coins_changed.emit()
	return true

static func buy_skin(skin_id: String) -> Dictionary:
	var def: Dictionary = SkinCatalog.get_skin(skin_id)
	if bool(def.get("vip", false)):
		return BillingService.request_vip_purchase(skin_id)
	if GameState.owned_skins.has(skin_id):
		GameState.selected_skin = skin_id
		GameState.appearance_changed.emit()
		return {"ok": true, "msg_ru": "Скин надет", "msg_en": "Skin equipped"}
	var price: int = int(def.get("price", 0))
	if not spend_coins(price):
		return {"ok": false, "msg_ru": "Недостаточно монет", "msg_en": "Not enough coins"}
	GameState.owned_skins.append(skin_id)
	GameState.selected_skin = skin_id
	GameState.appearance_changed.emit()
	SoundManager.play_sfx("craft")
	return {"ok": true, "msg_ru": "Куплено и надето!", "msg_en": "Purchased & equipped!"}

static func buy_shop_item(item_id: String, qty: int, price: int) -> bool:
	if not spend_coins(price):
		GameState.toast("Недостаточно монет" if GameState.lang == "ru" else "Not enough coins", Color("#ff7675"))
		return false
	var left: int = GameState.add_item(item_id, qty)
	if left > 0:
		GameState.ground_drops.append({"id": item_id, "qty": left, "dur": -1, "x": GameState.player_pos.x, "y": GameState.player_pos.y})
	SoundManager.play_sfx("pickup")
	GameState.toast("+%d %s" % [qty, GameData.get_item_name(item_id, GameState.lang)], Color("#9effb8"))
	return true

static func buy_special_offer(offer_id: String) -> bool:
	if GameState.special_offers_bought.has(offer_id):
		return false
	var offer: Dictionary = {}
	for o in VillageCatalog.SPECIAL_OFFERS:
		if str(o["id"]) == offer_id:
			offer = o
			break
	if offer.is_empty():
		return false
	if not spend_coins(int(offer.get("price", 999999))):
		GameState.toast("Недостаточно монет" if GameState.lang == "ru" else "Not enough coins", Color("#ff7675"))
		return false
	GameState.special_offers_bought.append(offer_id)
	var items: Dictionary = offer.get("items", {})
	for k in items.keys():
		var left: int = GameState.add_item(str(k), int(items[k]))
		if left > 0:
			GameState.ground_drops.append({"id": str(k), "qty": left, "dur": -1, "x": GameState.player_pos.x, "y": GameState.player_pos.y})
	SoundManager.play_sfx("quest_done")
	GameState.toast(str(offer.get("name_" + GameState.lang, "OK")), Color("#ffe885"))
	return true

static func sell_item(item_id: String, qty: int = 1) -> int:
	var unit: int = int(VillageCatalog.SELL_PRICES.get(item_id, 0))
	if unit <= 0:
		return 0
	if not GameState.remove_item(item_id, qty):
		return 0
	var earned: int = unit * qty
	add_coins(earned, GameData.get_item_name(item_id, GameState.lang))
	SoundManager.play_sfx("pickup")
	return earned

static func get_building_worker_count(bld_idx: int) -> int:
	var cnt: int = 0
	for v in GameState.villagers:
		if int(v.get("workplace_idx", -1)) == bld_idx:
			cnt += 1
	return cnt

static func calc_village_summary() -> Dictionary:
	var total_buildings: int = 0
	var housing_cap: int = 2 # Camp base capacity
	var raw_income: int = 0
	var upkeep: int = 0
	var defense: int = 0
	var food_prod: int = 0
	var mat_prod: int = 0
	var happy_bonus: int = 0

	for i in range(GameState.placed_buildings.size()):
		var b: Dictionary = GameState.placed_buildings[i]
		var bid: String = str(b.get("id", ""))
		if not VillageCatalog.is_village_building(bid):
			continue
		total_buildings += 1
		var lv: int = clampi(int(b.get("level", 1)), 1, 3)
		var lmult: float = VillageCatalog.get_level_mult(lv)
		var def: Dictionary = VillageCatalog.get_building_def(bid)
		var workers: int = get_building_worker_count(i)
		var worker_mult: float = 1.0 + float(workers) * 0.45
		housing_cap += int(round(float(def.get("housing", 0)) * (1.0 + float(lv - 1) * 0.5)))
		raw_income += int(round(float(def.get("income", 0)) * lmult * worker_mult))
		upkeep += int(round(float(def.get("upkeep", 0)) * (1.0 + float(lv - 1) * 0.35)))
		defense += int(round(float(def.get("defense", 0)) * lmult))
		food_prod += int(round(float(def.get("food_prod", 0)) * lmult * worker_mult))
		mat_prod += int(round(float(def.get("mat_prod", 0)) * lmult * worker_mult))
		happy_bonus += int(def.get("happiness", 0)) * lv

	# Villager food & wages upkeep + guard defense bonus
	var pop: int = GameState.villagers.size()
	var food_need: int = pop * 2
	upkeep += pop * 2
	for v in GameState.villagers:
		if str(v.get("role", "")) == "guard":
			defense += 12 + int(v.get("skill", 1)) * 4

	var happy: int = clampi(GameState.village_happiness + mini(25, happy_bonus / 2), 10, 100)
	var happy_mult: float = lerpf(0.6, 1.25, float(happy) / 100.0)
	var event_mult: float = 1.0
	var active_ev: String = str(GameState.active_village_event.get("id", ""))
	for ev in VillageCatalog.EVENTS:
		if str(ev["id"]) == active_ev:
			event_mult = float(ev.get("income_mult", 1.0))
			break

	var final_income: int = int(round(float(raw_income) * happy_mult * event_mult))
	var net_income: int = final_income - upkeep
	var v_level: int = clampi(1 + total_buildings / 3 + pop / 3, 1, 10)

	return {
		"buildings": total_buildings,
		"population": pop,
		"housing_cap": housing_cap,
		"level": v_level,
		"income": final_income,
		"upkeep": upkeep,
		"net_income": net_income,
		"food_prod": food_prod,
		"food_need": food_need,
		"mat_prod": mat_prod,
		"defense": defense,
		"happiness": happy,
	}

static func process_new_day(day_num: int) -> Dictionary:
	# Strictly prevent double-claiming the same day's income!
	if day_num <= GameState.last_income_day:
		return {"processed": false}
	GameState.last_income_day = day_num

	var s: Dictionary = calc_village_summary()
	GameState.village_food = maxi(0, GameState.village_food + int(s["food_prod"]) - int(s["food_need"]))
	GameState.village_materials = maxi(0, GameState.village_materials + int(s["mat_prod"]))
	if GameState.village_food <= 0 and int(s["population"]) > 0:
		GameState.village_happiness = clampi(GameState.village_happiness - 8, 10, 100)
	else:
		GameState.village_happiness = clampi(GameState.village_happiness + 3, 10, 100)

	var net: int = int(s["net_income"])
	if net > 0:
		add_coins(net, "Деревня" if GameState.lang == "ru" else "Village")
	elif net < 0:
		# Upkeep never drops balance below 0
		GameState.coins = maxi(0, GameState.coins + net)
		GameState.coins_changed.emit()

	# Roll a random village event once village has started
	var triggered_ev: Dictionary = {}
	if int(s["buildings"]) >= 1 and randf() < 0.55:
		triggered_ev = _trigger_random_event()
	else:
		GameState.active_village_event = {}

	GameState.village_changed.emit()
	return {"processed": true, "summary": s, "net": net, "event": triggered_ev}

static func _trigger_random_event() -> Dictionary:
	var ev: Dictionary = VillageCatalog.EVENTS[randi() % VillageCatalog.EVENTS.size()]
	var eid: String = str(ev["id"])
	GameState.active_village_event = ev.duplicate(true)
	GameState.village_happiness = clampi(GameState.village_happiness + int(ev.get("happiness", 0)), 10, 100)
	match eid:
		"caravan":
			add_coins(80, "Караван" if GameState.lang == "ru" else "Caravan")
		"treasure":
			add_coins(120, "Клад" if GameState.lang == "ru" else "Treasure")
		"rare_merchant":
			GameState.add_item("crystal", 2)
		"food_shortage":
			GameState.village_food = maxi(0, GameState.village_food - 12)
		"new_settler":
			invite_villager(true)
		"raid":
			GameState.village_raid_pending = true
	GameState.toast(str(ev["name_" + GameState.lang]), Color("#ffcf70"))
	return ev

static func invite_villager(free_invite: bool = false) -> bool:
	var s: Dictionary = calc_village_summary()
	if GameState.villagers.size() >= int(s["housing_cap"]) and not free_invite:
		GameState.toast("Нужен дом для нового жителя!" if GameState.lang == "ru" else "Build a house for more residents!", Color("#ff9977"))
		return false
	if not free_invite:
		if not spend_coins(45):
			GameState.toast("Нужно 45 монет" if GameState.lang == "ru" else "Need 45 coins", Color("#ff9977"))
			return false
	# Pick next NPC role not yet invited (or repeat guard/farmer)
	var pick_def: Dictionary = VillageCatalog.NPCS[GameState.villagers.size() % VillageCatalog.NPCS.size()]
	for n in VillageCatalog.NPCS:
		var exists := false
		for v in GameState.villagers:
			if str(v.get("npc_id", "")) == str(n["id"]):
				exists = true
				break
		if not exists:
			pick_def = n
			break
	GameState.villagers.append({
		"npc_id": str(pick_def["id"]),
		"name_ru": str(pick_def["name_ru"]),
		"name_en": str(pick_def["name_en"]),
		"role": str(pick_def["role"]),
		"skill": 1,
		"happiness": 80,
		"workplace_idx": -1,
	})
	SoundManager.play_sfx("quest_done")
	GameState.village_changed.emit()
	return true

static func upgrade_building(bld_idx: int) -> bool:
	if bld_idx < 0 or bld_idx >= GameState.placed_buildings.size():
		return false
	var b: Dictionary = GameState.placed_buildings[bld_idx]
	var lv: int = int(b.get("level", 1))
	if lv >= 3:
		return false
	var cost: Dictionary = VillageCatalog.get_upgrade_cost(str(b["id"]), lv)
	var coin_cost: int = int(cost.get("coins", 0))
	var mat_cost: Dictionary = cost.duplicate()
	mat_cost.erase("coins")
	if GameState.coins < coin_cost or not GameState.has_items(mat_cost):
		GameState.toast("Не хватает ресурсов или монет" if GameState.lang == "ru" else "Need more resources or coins", Color("#ff8866"))
		return false
	spend_coins(coin_cost)
	GameState.consume_dict(mat_cost)
	b["level"] = lv + 1
	b["max_hp"] = int(round(float(b.get("max_hp", 150)) * 1.45))
	b["hp"] = b["max_hp"]
	GameState.add_xp(35 * lv)
	SoundManager.play_sfx("level_up")
	GameState.village_changed.emit()
	GameState.toast("%s → Ур. %d!" % [VillageCatalog.get_building_def(str(b["id"])).get("name_" + GameState.lang, b["id"]), lv + 1], Color("#ffe466"))
	return true
