class_name VillageCatalog
extends RefCounted

# Centralized data catalog for:
# - 15 ready-made upgradeable village buildings (Levels 1-3)
# - 12 living village NPC professions, names, schedules, trades & quests
# - Shop utility items & special offers
# - 8 random village events

const VILLAGE_BUILDINGS: Dictionary = {
	"small_house": {
		"name_ru": "Малый дом", "name_en": "Small House",
		"req": {"wood": 8, "stone": 4}, "hp": 180, "solid": true, "housing": 2,
		"income": 0, "upkeep": 4, "max_workers": 0, "defense": 0, "food_prod": 0, "mat_prod": 0,
		"desc_ru": "Уютный дом (+2 жителя).", "desc_en": "Cozy home (+2 residents).",
	},
	"big_house": {
		"name_ru": "Большой дом", "name_en": "Large House",
		"req": {"wood": 14, "stone": 8, "clay": 3}, "hp": 260, "solid": true, "housing": 4,
		"income": 0, "upkeep": 8, "max_workers": 0, "defense": 0, "food_prod": 0, "mat_prod": 0,
		"desc_ru": "Просторный дом (+4 жителя).", "desc_en": "Spacious home (+4 residents).",
	},
	"stone_house": {
		"name_ru": "Каменный дом", "name_en": "Stone House",
		"req": {"stone": 16, "wood": 6, "clay": 4}, "hp": 380, "solid": true, "housing": 5,
		"income": 0, "upkeep": 10, "max_workers": 0, "defense": 10, "food_prod": 0, "mat_prod": 0,
		"desc_ru": "Крепкий дом (+5 жителей, +защита).", "desc_en": "Sturdy home (+5 residents, +defense).",
	},
	"farm_b": {
		"name_ru": "Ферма", "name_en": "Farm",
		"req": {"wood": 8, "fiber": 4, "clay": 2}, "hp": 160, "solid": true, "housing": 0,
		"income": 30, "upkeep": 6, "max_workers": 2, "defense": 0, "food_prod": 8, "mat_prod": 0,
		"worker_role": "farmer",
		"desc_ru": "Доход +30 мон./день и еда.", "desc_en": "+30 coins/day & food.",
	},
	"smithy": {
		"name_ru": "Кузница", "name_en": "Smithy",
		"req": {"stone": 10, "wood": 8, "iron_ore": 4}, "hp": 280, "solid": true, "housing": 0,
		"income": 60, "upkeep": 12, "max_workers": 2, "defense": 5, "food_prod": 0, "mat_prod": 4,
		"worker_role": "blacksmith", "station": "anvil", "light": true, "warmth": true,
		"desc_ru": "Доход +60 мон./день, наковальня.", "desc_en": "+60 coins/day, anvil station.",
	},
	"shop_b": {
		"name_ru": "Магазин", "name_en": "Shop",
		"req": {"wood": 12, "stone": 4, "cloth": 2}, "hp": 200, "solid": true, "housing": 0,
		"income": 50, "upkeep": 8, "max_workers": 2, "defense": 0, "food_prod": 0, "mat_prod": 0,
		"worker_role": "merchant",
		"desc_ru": "Доход +50 мон./день, торговля.", "desc_en": "+50 coins/day, trade hub.",
	},
	"tavern": {
		"name_ru": "Таверна", "name_en": "Tavern",
		"req": {"wood": 14, "stone": 6, "cloth": 2}, "hp": 240, "solid": true, "housing": 1,
		"income": 70, "upkeep": 14, "max_workers": 2, "defense": 0, "food_prod": 3, "mat_prod": 0, "happiness": 12,
		"worker_role": "cook", "light": true, "warmth": true,
		"desc_ru": "Доход +70 мон./день, +счастье.", "desc_en": "+70 coins/day, +happiness.",
	},
	"warehouse": {
		"name_ru": "Склад", "name_en": "Warehouse",
		"req": {"wood": 10, "stone": 6}, "hp": 260, "solid": true, "housing": 0,
		"income": 15, "upkeep": 5, "max_workers": 1, "defense": 5, "food_prod": 0, "mat_prod": 5,
		"desc_ru": "Хранилище припасов деревни.", "desc_en": "Village supply warehouse.",
	},
	"barracks": {
		"name_ru": "Казарма", "name_en": "Barracks",
		"req": {"stone": 12, "wood": 10, "iron_ingot": 2}, "hp": 360, "solid": true, "housing": 2,
		"income": 0, "upkeep": 14, "max_workers": 2, "defense": 30, "food_prod": 0, "mat_prod": 0,
		"worker_role": "guard",
		"desc_ru": "Усиливает охрану (+30 защиты).", "desc_en": "Trains guards (+30 defense).",
	},
	"town_hall": {
		"name_ru": "Ратуша", "name_en": "Town Hall",
		"req": {"stone": 18, "wood": 14, "iron_ingot": 3}, "hp": 460, "solid": true, "housing": 2,
		"income": 45, "upkeep": 15, "max_workers": 2, "defense": 20, "food_prod": 0, "mat_prod": 0, "happiness": 10,
		"worker_role": "elder",
		"desc_ru": "Центр деревни (+уровень, +доход).", "desc_en": "Village center (+level, +income).",
	},
	"sawmill": {
		"name_ru": "Лесопилка", "name_en": "Sawmill",
		"req": {"wood": 10, "stone": 4}, "hp": 180, "solid": true, "housing": 0,
		"income": 40, "upkeep": 7, "max_workers": 2, "defense": 0, "food_prod": 0, "mat_prod": 8,
		"worker_role": "builder",
		"desc_ru": "Доход +40 мон./день и дерево.", "desc_en": "+40 coins/day & wood.",
	},
	"mine_b": {
		"name_ru": "Шахта", "name_en": "Mine",
		"req": {"wood": 8, "stone": 12, "rope": 2}, "hp": 300, "solid": true, "housing": 0,
		"income": 50, "upkeep": 10, "max_workers": 2, "defense": 0, "food_prod": 0, "mat_prod": 7,
		"worker_role": "miner",
		"desc_ru": "Доход +50 мон./день и руда.", "desc_en": "+50 coins/day & ore.",
	},
	"fisher_hut": {
		"name_ru": "Хижина рыбака", "name_en": "Fisher Hut",
		"req": {"wood": 8, "rope": 2, "fiber": 3}, "hp": 160, "solid": true, "housing": 1,
		"income": 25, "upkeep": 5, "max_workers": 1, "defense": 0, "food_prod": 6, "mat_prod": 0,
		"worker_role": "fisher",
		"desc_ru": "Доход +25 мон./день и рыба.", "desc_en": "+25 coins/day & fish.",
	},
	"alchemy_lab": {
		"name_ru": "Лаборатория", "name_en": "Alchemy Lab",
		"req": {"wood": 10, "stone": 8, "crystal": 3}, "hp": 220, "solid": true, "housing": 0,
		"income": 55, "upkeep": 12, "max_workers": 1, "defense": 0, "food_prod": 0, "mat_prod": 3,
		"worker_role": "alchemist", "station": "alchemy", "light": true,
		"desc_ru": "Доход +55 мон./день, алхим. стол.", "desc_en": "+55 coins/day, alchemy table.",
	},
	"defense_tower": {
		"name_ru": "Башня охраны", "name_en": "Defense Tower",
		"req": {"stone": 12, "wood": 6, "iron_ingot": 1}, "hp": 380, "solid": true, "housing": 0,
		"income": 0, "upkeep": 6, "max_workers": 1, "defense": 35, "food_prod": 0, "mat_prod": 0,
		"worker_role": "guard", "turret": true,
		"desc_ru": "Автоматически стреляет по врагам!", "desc_en": "Automatically shoots enemies!",
	},
	"spike_trap": {
		"name_ru": "Ловушка", "name_en": "Spike Trap",
		"req": {"wood": 3, "stone": 3}, "hp": 100, "solid": false, "housing": 0,
		"income": 0, "upkeep": 0, "max_workers": 0, "defense": 12, "food_prod": 0, "mat_prod": 0,
		"trap": true,
		"desc_ru": "Наносит урон врагам при наступании.", "desc_en": "Damages enemies that step on it.",
	},
	"village_gate": {
		"name_ru": "Ворота", "name_en": "Village Gate",
		"req": {"wood": 6, "stone": 4}, "hp": 280, "solid": false, "housing": 0,
		"income": 0, "upkeep": 0, "max_workers": 0, "defense": 14, "food_prod": 0, "mat_prod": 0,
		"desc_ru": "Укреплённый проход для деревни.", "desc_en": "Fortified village gateway.",
	},
}

# 12 Distinct Living Village NPCs
const NPCS: Array = [
	{"id": "merchant", "role": "merchant", "name_ru": "Борис", "name_en": "Boris", "title_ru": "Торговец", "title_en": "Merchant", "work_bld": "shop_b", "home_off": Vector2(-3, -2), "c1": "#8f4a2e", "c2": "#e8c35f", "c3": "#f0c69e", "c4": "#3b2c24", "head": "tricorn", "trade_buy": "clean_water", "trade_price": 18, "quest": {"goal": "gather", "target": "berries", "count": 4, "reward_coins": 65, "desc_ru": "Принеси 4 ягоды", "desc_en": "Bring 4 berries"}},
	{"id": "blacksmith", "role": "blacksmith", "name_ru": "Гром", "name_en": "Grom", "title_ru": "Кузнец", "title_en": "Blacksmith", "work_bld": "smithy", "home_off": Vector2(3, -2), "c1": "#543a2b", "c2": "#3a3f47", "c3": "#e0ae84", "c4": "#2b211d", "head": "bandana", "trade_buy": "iron_ingot", "trade_price": 45, "quest": {"goal": "gather", "target": "iron_ore", "count": 3, "reward_coins": 90, "desc_ru": "Добудь 3 жел. руды", "desc_en": "Mine 3 iron ore"}},
	{"id": "farmer", "role": "farmer", "name_ru": "Мира", "name_en": "Mira", "title_ru": "Фермер", "title_en": "Farmer", "work_bld": "farm_b", "home_off": Vector2(-4, 2), "c1": "#668c3d", "c2": "#a67542", "c3": "#f2cba5", "c4": "#d9b968", "head": "feathers", "trade_buy": "seeds", "trade_price": 10, "quest": {"goal": "gather", "target": "fiber", "count": 5, "reward_coins": 55, "desc_ru": "Собери 5 волокна", "desc_en": "Gather 5 fiber"}},
	{"id": "builder", "role": "builder", "name_ru": "Ден", "name_en": "Den", "title_ru": "Строитель", "title_en": "Builder", "work_bld": "sawmill", "home_off": Vector2(4, 2), "c1": "#8f5f2e", "c2": "#4d6175", "c3": "#e8b992", "c4": "#c99630", "head": "miner", "trade_buy": "wood", "trade_price": 8, "quest": {"goal": "build", "target": "*", "count": 1, "reward_coins": 80, "desc_ru": "Построй любое здание", "desc_en": "Build any structure"}},
	{"id": "hunter", "role": "hunter", "name_ru": "Каи", "name_en": "Kai", "title_ru": "Охотник", "title_en": "Hunter", "work_bld": "small_house", "home_off": Vector2(-2, 4), "c1": "#38633b", "c2": "#785333", "c3": "#e3b38c", "c4": "#254528", "head": "hood", "trade_buy": "raw_meat", "trade_price": 16, "quest": {"goal": "kill", "target": "*", "count": 3, "reward_coins": 85, "desc_ru": "Победи 3 существ", "desc_en": "Defeat 3 creatures"}},
	{"id": "healer", "role": "healer", "name_ru": "Ева", "name_en": "Eva", "title_ru": "Лекарь", "title_en": "Healer", "work_bld": "alchemy_lab", "home_off": Vector2(2, 4), "c1": "#dce6f0", "c2": "#47b87a", "c3": "#f5d3b5", "c4": "#80523d", "head": "none", "trade_buy": "heal_potion", "trade_price": 40, "quest": {"goal": "gather", "target": "herb", "count": 3, "reward_coins": 75, "desc_ru": "Собери 3 травы", "desc_en": "Gather 3 herbs"}},
	{"id": "elder", "role": "elder", "name_ru": "Архип", "name_en": "Archip", "title_ru": "Староста", "title_en": "Elder", "work_bld": "town_hall", "home_off": Vector2(0, -3), "c1": "#4b5a70", "c2": "#d4a442", "c3": "#e8c4a8", "c4": "#d9dee3", "head": "crown", "trade_buy": "crystal", "trade_price": 65, "quest": {"goal": "build", "target": "small_house", "count": 1, "reward_coins": 120, "desc_ru": "Построй малый дом", "desc_en": "Build a Small House"}},
	{"id": "fisher", "role": "fisher", "name_ru": "Тим", "name_en": "Tim", "title_ru": "Рыбак", "title_en": "Fisher", "work_bld": "fisher_hut", "home_off": Vector2(-5, 0), "c1": "#356e85", "c2": "#9c8056", "c3": "#ebbc94", "c4": "#4f3a2a", "head": "bandana", "trade_buy": "raw_fish", "trade_price": 15, "quest": {"goal": "gather", "target": "raw_fish", "count": 1, "reward_coins": 60, "desc_ru": "Поймай 1 рыбу", "desc_en": "Catch 1 fish"}},
	{"id": "miner", "role": "miner", "name_ru": "Брам", "name_en": "Bram", "title_ru": "Шахтёр", "title_en": "Miner", "work_bld": "mine_b", "home_off": Vector2(5, 0), "c1": "#5c4d42", "c2": "#485261", "c3": "#e0ae84", "c4": "#d49f2f", "head": "miner", "trade_buy": "stone", "trade_price": 7, "quest": {"goal": "gather", "target": "stone", "count": 6, "reward_coins": 65, "desc_ru": "Добудь 6 камня", "desc_en": "Mine 6 stone"}},
	{"id": "guard", "role": "guard", "name_ru": "Сокол", "name_en": "Falcon", "title_ru": "Охранник", "title_en": "Guard", "work_bld": "barracks", "home_off": Vector2(0, 3), "c1": "#3d567a", "c2": "#b83e48", "c3": "#edc098", "c4": "#8d99a6", "head": "helmet", "trade_buy": "wood_spear", "trade_price": 38, "quest": {"goal": "kill", "target": "*", "count": 2, "reward_coins": 80, "desc_ru": "Защити окрестности (2)", "desc_en": "Defend outskirts (2)"}},
	{"id": "cook", "role": "cook", "name_ru": "Ольга", "name_en": "Olga", "title_ru": "Повар", "title_en": "Cook", "work_bld": "tavern", "home_off": Vector2(-3, 2), "c1": "#d9d2c5", "c2": "#b85c38", "c3": "#f2cba5", "c4": "#f2f2f2", "head": "turban", "trade_buy": "stew", "trade_price": 36, "quest": {"goal": "gather", "target": "mushroom", "count": 3, "reward_coins": 60, "desc_ru": "Принеси 3 гриба", "desc_en": "Bring 3 mushrooms"}},
	{"id": "alchemist", "role": "alchemist", "name_ru": "Зоя", "name_en": "Zoya", "title_ru": "Алхимик", "title_en": "Alchemist", "work_bld": "alchemy_lab", "home_off": Vector2(3, 2), "c1": "#48356b", "c2": "#54e39c", "c3": "#edd0b8", "c4": "#2e2047", "head": "wizard", "trade_buy": "energy_elixir", "trade_price": 55, "quest": {"goal": "gather", "target": "crystal", "count": 2, "reward_coins": 110, "desc_ru": "Найди 2 осколка Эха", "desc_en": "Find 2 Echo Shards"}},
]

# Shop Utility Items (coins)
const SHOP_ITEMS: Array = [
	{"id": "berries", "qty": 5, "price": 20},
	{"id": "clean_water", "qty": 3, "price": 28},
	{"id": "cooked_meat", "qty": 2, "price": 38},
	{"id": "stew", "qty": 1, "price": 35},
	{"id": "heal_potion", "qty": 2, "price": 65},
	{"id": "antidote", "qty": 1, "price": 45},
	{"id": "energy_elixir", "qty": 1, "price": 55},
	{"id": "wood", "qty": 10, "price": 35},
	{"id": "stone", "qty": 10, "price": 35},
	{"id": "iron_ore", "qty": 5, "price": 55},
	{"id": "iron_ingot", "qty": 3, "price": 85},
	{"id": "crystal", "qty": 2, "price": 95},
	{"id": "rope", "qty": 4, "price": 30},
	{"id": "cloth", "qty": 4, "price": 36},
	{"id": "seeds", "qty": 6, "price": 22},
	{"id": "bag_upgrade", "qty": 1, "price": 180},
]

# Special limited bundles in Shop tab 5
const SPECIAL_OFFERS: Array = [
	{"id": "offer_starter", "name_ru": "Набор выжившего", "name_en": "Survivor Pack", "price": 95, "items": {"wood": 15, "stone": 15, "clean_water": 4, "cooked_meat": 4}, "desc_ru": "Всё для быстрого старта базы!", "desc_en": "Everything for a fast base start!"},
	{"id": "offer_builder", "name_ru": "Пак строителя", "name_en": "Builder Bundle", "price": 160, "items": {"wood": 25, "stone": 20, "clay": 10, "iron_ingot": 4}, "desc_ru": "Ресурсы для 2-3 зданий деревни.", "desc_en": "Resources for 2-3 village buildings."},
	{"id": "offer_alchemist", "name_ru": "Аптечка героя", "name_en": "Hero Medkit", "price": 140, "items": {"heal_potion": 4, "antidote": 2, "energy_elixir": 2}, "desc_ru": "Подготовка к битве с боссом.", "desc_en": "Prepare for a boss battle."},
	{"id": "offer_relic", "name_ru": "Тайник руин", "name_en": "Ruin Stash", "price": 240, "items": {"crystal": 6, "iron_ingot": 6, "hide": 6}, "desc_ru": "Редкие материалы со скидкой.", "desc_en": "Rare materials at a discount."},
]

# Sell prices for resources
const SELL_PRICES: Dictionary = {
	"stick": 2, "wood": 4, "stone": 4, "fiber": 3, "clay": 5, "sand": 3,
	"berries": 4, "mushroom": 5, "herb": 7, "iron_ore": 11, "iron_ingot": 24,
	"crystal": 28, "hide": 10, "bone": 7, "spore": 14, "raw_meat": 7, "raw_fish": 8,
}

# 8 Random Village Events
const EVENTS: Array = [
	{"id": "raid", "name_ru": "Нападение монстров!", "name_en": "Monster Raid!", "desc_ru": "Защищайте деревню от захватчиков!", "desc_en": "Defend the village from raiders!", "income_mult": 0.9, "happiness": -6},
	{"id": "food_shortage", "name_ru": "Нехватка еды", "name_en": "Food Shortage", "desc_ru": "Запасы еды истощены (-еда).", "desc_en": "Food reserves dropped.", "income_mult": 0.85, "happiness": -8},
	{"id": "caravan", "name_ru": "Торговый караван", "name_en": "Trade Caravan", "desc_ru": "Прибыли купцы! (+80 монет).", "desc_en": "Merchants arrived! (+80 coins).", "income_mult": 1.35, "happiness": 6},
	{"id": "festival", "name_ru": "Праздник деревни", "name_en": "Village Festival", "desc_ru": "Жители рады (+счастье, +доход).", "desc_en": "Villagers celebrate (+happiness, +income).", "income_mult": 1.25, "happiness": 15},
	{"id": "new_settler", "name_ru": "Прибытие жителя", "name_en": "New Settler", "desc_ru": "К деревне присоединился путник!", "desc_en": "A traveler joined the village!", "income_mult": 1.0, "happiness": 8},
	{"id": "rare_merchant", "name_ru": "Редкий торговец", "name_en": "Rare Merchant", "desc_ru": "Подарок от купца (+2 осколка Эха).", "desc_en": "Gift from merchant (+2 Echo Shards).", "income_mult": 1.2, "happiness": 5},
	{"id": "bad_harvest", "name_ru": "Неурожай", "name_en": "Bad Harvest", "desc_ru": "Доход ферм временно снижен.", "desc_en": "Farm income temporarily lowered.", "income_mult": 0.75, "happiness": -5},
	{"id": "treasure", "name_ru": "Находка сокровищ!", "name_en": "Treasure Found!", "desc_ru": "Жители откопали сундук (+120 мон.).", "desc_en": "Villagers unearthed a chest (+120 coins).", "income_mult": 1.15, "happiness": 10},
]

static func is_village_building(bid: String) -> bool:
	return VILLAGE_BUILDINGS.has(bid)

static func get_building_def(bid: String) -> Dictionary:
	if VILLAGE_BUILDINGS.has(bid):
		return VILLAGE_BUILDINGS[bid]
	return GameData.BUILDINGS.get(bid, {})

static func get_upgrade_cost(bid: String, current_level: int) -> Dictionary:
	var def: Dictionary = get_building_def(bid)
	var base: Dictionary = def.get("req", {})
	var mult: float = 1.0 if current_level == 1 else 1.7
	var out: Dictionary = {}
	for k in base.keys():
		out[str(k)] = maxi(2, int(round(float(base[k]) * mult)))
	out["coins"] = 65 * current_level
	return out

static func get_level_mult(level: int) -> float:
	if level >= 3: return 1.85
	if level == 2: return 1.4
	return 1.0

static func get_npc_def(npc_id: String) -> Dictionary:
	for n in NPCS:
		if str(n["id"]) == npc_id:
			return n
	return NPCS[0]

# Ready-made house blueprints (place whole structure at once for resources).
# Parts are relative to the anchor tile (0,0) chosen by the player.
# "req" is the TOTAL resource cost (charged on placement). Parts are spawned as normal buildings.
const READY_HOMES: Dictionary = {
	"starter_cabin": {
		"name_ru": "Малый деревянный дом",
		"name_en": "Small Wooden Cabin",
		"desc_ru": "Готовый дом 4x4: стены, пол, дверь, кровать, костёр, сундук.",
		"desc_en": "Ready 4x4 home: walls, floor, door, bed, campfire, chest.",
		"icon": "small_house",
		"req": {"wood": 38, "stone": 6, "fiber": 2, "stick": 2},
		"parts": [
			{"dx": 0, "dy": 0, "id": "wood_wall"}, {"dx": 1, "dy": 0, "id": "wood_wall"}, {"dx": 2, "dy": 0, "id": "wood_wall"}, {"dx": 3, "dy": 0, "id": "wood_wall"},
			{"dx": 0, "dy": 1, "id": "wood_wall"}, {"dx": 1, "dy": 1, "id": "foundation"}, {"dx": 2, "dy": 1, "id": "foundation"}, {"dx": 3, "dy": 1, "id": "wood_wall"},
			{"dx": 0, "dy": 2, "id": "wood_wall"}, {"dx": 1, "dy": 2, "id": "foundation"}, {"dx": 2, "dy": 2, "id": "foundation"}, {"dx": 3, "dy": 2, "id": "wood_wall"},
			{"dx": 0, "dy": 3, "id": "wood_wall"}, {"dx": 1, "dy": 3, "id": "door"}, {"dx": 2, "dy": 3, "id": "wood_wall"}, {"dx": 3, "dy": 3, "id": "wood_wall"},
			{"dx": 1, "dy": 1, "id": "bed"}, {"dx": 2, "dy": 1, "id": "chest"}, {"dx": 2, "dy": 2, "id": "campfire"},
		]
	},
	"large_wood_house": {
		"name_ru": "Большой деревянный дом",
		"name_en": "Large Wooden House",
		"desc_ru": "Просторный дом 5x5: пол, мебель, костёр, светильник, верстак.",
		"desc_en": "Spacious 5x5 home: floor, furniture, campfire, lantern, workbench.",
		"icon": "big_house",
		"req": {"wood": 62, "stone": 8, "fiber": 4, "stick": 4, "rope": 2, "cloth": 2},
		"parts": [
			{"dx": 0, "dy": 0, "id": "wood_wall"}, {"dx": 1, "dy": 0, "id": "wood_wall"}, {"dx": 2, "dy": 0, "id": "wood_wall"}, {"dx": 3, "dy": 0, "id": "wood_wall"}, {"dx": 4, "dy": 0, "id": "wood_wall"},
			{"dx": 0, "dy": 1, "id": "wood_wall"}, {"dx": 1, "dy": 1, "id": "foundation"}, {"dx": 2, "dy": 1, "id": "foundation"}, {"dx": 3, "dy": 1, "id": "foundation"}, {"dx": 4, "dy": 1, "id": "wood_wall"},
			{"dx": 0, "dy": 2, "id": "wood_wall"}, {"dx": 1, "dy": 2, "id": "foundation"}, {"dx": 2, "dy": 2, "id": "foundation"}, {"dx": 3, "dy": 2, "id": "foundation"}, {"dx": 4, "dy": 2, "id": "wood_wall"},
			{"dx": 0, "dy": 3, "id": "wood_wall"}, {"dx": 1, "dy": 3, "id": "foundation"}, {"dx": 2, "dy": 3, "id": "foundation"}, {"dx": 3, "dy": 3, "id": "foundation"}, {"dx": 4, "dy": 3, "id": "wood_wall"},
			{"dx": 0, "dy": 4, "id": "wood_wall"}, {"dx": 1, "dy": 4, "id": "wood_wall"}, {"dx": 2, "dy": 4, "id": "door"}, {"dx": 3, "dy": 4, "id": "wood_wall"}, {"dx": 4, "dy": 4, "id": "wood_wall"},
			{"dx": 1, "dy": 1, "id": "bed"}, {"dx": 3, "dy": 1, "id": "chest"}, {"dx": 2, "dy": 2, "id": "campfire"}, {"dx": 3, "dy": 2, "id": "workbench"}, {"dx": 1, "dy": 3, "id": "torch"},
		]
	},
	"stone_house_ready": {
		"name_ru": "Каменный дом",
		"name_en": "Stone House",
		"desc_ru": "Крепкий дом 4x4 из камня: тёплый, прочный, с мебелью.",
		"desc_en": "Sturdy 4x4 stone home: warm, durable, furnished.",
		"icon": "stone_house",
		"req": {"stone": 44, "wood": 16, "clay": 8, "fiber": 2, "stick": 2, "rope": 1, "cloth": 2},
		"parts": [
			{"dx": 0, "dy": 0, "id": "stone_wall"}, {"dx": 1, "dy": 0, "id": "stone_wall"}, {"dx": 2, "dy": 0, "id": "stone_wall"}, {"dx": 3, "dy": 0, "id": "stone_wall"},
			{"dx": 0, "dy": 1, "id": "stone_wall"}, {"dx": 1, "dy": 1, "id": "foundation"}, {"dx": 2, "dy": 1, "id": "foundation"}, {"dx": 3, "dy": 1, "id": "stone_wall"},
			{"dx": 0, "dy": 2, "id": "stone_wall"}, {"dx": 1, "dy": 2, "id": "foundation"}, {"dx": 2, "dy": 2, "id": "foundation"}, {"dx": 3, "dy": 2, "id": "stone_wall"},
			{"dx": 0, "dy": 3, "id": "stone_wall"}, {"dx": 1, "dy": 3, "id": "door"}, {"dx": 2, "dy": 3, "id": "stone_wall"}, {"dx": 3, "dy": 3, "id": "stone_wall"},
			{"dx": 1, "dy": 1, "id": "bed"}, {"dx": 2, "dy": 1, "id": "chest"}, {"dx": 2, "dy": 2, "id": "campfire"},
		]
	},
	"workshop_house": {
		"name_ru": "Дом-мастерская",
		"name_en": "Workshop House",
		"desc_ru": "Дом 5x4 с верстаком, печью и наковальней внутри.",
		"desc_en": "5x4 home with workbench, furnace and anvil inside.",
		"icon": "smithy",
		"req": {"wood": 34, "stone": 20, "clay": 4, "iron_ingot": 4, "fiber": 2, "stick": 2, "rope": 1, "cloth": 2},
		"parts": [
			{"dx": 0, "dy": 0, "id": "wood_wall"}, {"dx": 1, "dy": 0, "id": "wood_wall"}, {"dx": 2, "dy": 0, "id": "wood_wall"}, {"dx": 3, "dy": 0, "id": "wood_wall"}, {"dx": 4, "dy": 0, "id": "wood_wall"},
			{"dx": 0, "dy": 1, "id": "wood_wall"}, {"dx": 1, "dy": 1, "id": "foundation"}, {"dx": 2, "dy": 1, "id": "foundation"}, {"dx": 3, "dy": 1, "id": "foundation"}, {"dx": 4, "dy": 1, "id": "wood_wall"},
			{"dx": 0, "dy": 2, "id": "wood_wall"}, {"dx": 1, "dy": 2, "id": "foundation"}, {"dx": 2, "dy": 2, "id": "foundation"}, {"dx": 3, "dy": 2, "id": "foundation"}, {"dx": 4, "dy": 2, "id": "wood_wall"},
			{"dx": 0, "dy": 3, "id": "wood_wall"}, {"dx": 1, "dy": 3, "id": "wood_wall"}, {"dx": 2, "dy": 3, "id": "door"}, {"dx": 3, "dy": 3, "id": "wood_wall"}, {"dx": 4, "dy": 3, "id": "wood_wall"},
			{"dx": 1, "dy": 1, "id": "bed"}, {"dx": 3, "dy": 1, "id": "chest"}, {"dx": 1, "dy": 2, "id": "workbench"}, {"dx": 2, "dy": 2, "id": "furnace"}, {"dx": 3, "dy": 2, "id": "anvil"},
		]
	},
	"farmstead_house": {
		"name_ru": "Фермерская усадьба",
		"name_en": "Farmstead",
		"desc_ru": "Дом 4x4 с грядками и забором рядом для фермы.",
		"desc_en": "4x4 home with plots and a fence for farming.",
		"icon": "farm_b",
		"req": {"wood": 40, "stone": 6, "fiber": 2, "stick": 8, "clay": 3, "rope": 1, "cloth": 2},
		"parts": [
			{"dx": 0, "dy": 0, "id": "wood_wall"}, {"dx": 1, "dy": 0, "id": "wood_wall"}, {"dx": 2, "dy": 0, "id": "wood_wall"}, {"dx": 3, "dy": 0, "id": "wood_wall"},
			{"dx": 0, "dy": 1, "id": "wood_wall"}, {"dx": 1, "dy": 1, "id": "foundation"}, {"dx": 2, "dy": 1, "id": "foundation"}, {"dx": 3, "dy": 1, "id": "wood_wall"},
			{"dx": 0, "dy": 2, "id": "wood_wall"}, {"dx": 1, "dy": 2, "id": "foundation"}, {"dx": 2, "dy": 2, "id": "foundation"}, {"dx": 3, "dy": 2, "id": "wood_wall"},
			{"dx": 0, "dy": 3, "id": "wood_wall"}, {"dx": 1, "dy": 3, "id": "door"}, {"dx": 2, "dy": 3, "id": "wood_wall"}, {"dx": 3, "dy": 3, "id": "wood_wall"},
			{"dx": 1, "dy": 1, "id": "bed"}, {"dx": 2, "dy": 2, "id": "chest"},
			{"dx": 4, "dy": 1, "id": "farm_plot"}, {"dx": 4, "dy": 2, "id": "farm_plot"}, {"dx": 5, "dy": 1, "id": "farm_plot"}, {"dx": 5, "dy": 2, "id": "farm_plot"},
			{"dx": 4, "dy": 0, "id": "fence"}, {"dx": 5, "dy": 0, "id": "fence"}, {"dx": 5, "dy": 3, "id": "fence"}, {"dx": 4, "dy": 3, "id": "fence"},
		]
	},
}

static func is_ready_home(bid: String) -> bool:
	return READY_HOMES.has(bid)

static func get_ready_home(bid: String) -> Dictionary:
	return READY_HOMES.get(bid, {})

static func get_home_total_req(bid: String) -> Dictionary:
	var h: Dictionary = get_ready_home(bid)
	return h.get("req", {})
