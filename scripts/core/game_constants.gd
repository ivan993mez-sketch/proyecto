class_name GameConstants
extends RefCounted

const TILE_SIZE: int = 24
const WORLD_W: int = 96
const WORLD_H: int = 96
const SAVE_VERSION: int = 2
const MAX_COINS: int = 999999999
const MAX_SAVE_SLOTS: int = 3
const BASE_INVENTORY_SLOTS: int = 24
const BASE_MAX_WEIGHT: float = 45.0

# Day cycle duration in real seconds (10 minutes per full day feels great on mobile)
const DAY_DURATION_SEC: float = 420.0

enum Biome {
	FOREST = 0,
	MEADOW = 1,
	SWAMP = 2,
	MOUNTAIN = 3,
	SNOW = 4,
	WASTELAND = 5,
	DUNGEON = 6,
}

enum Tile {
	WATER = 0,
	DEEP_WATER = 1,
	GRASS = 2,
	MEADOW_GRASS = 3,
	DIRT_ROAD = 4,
	SWAMP_MUD = 5,
	MOUNTAIN_ROCK = 6,
	SNOW = 7,
	WASTELAND_DIRT = 8,
	RUIN_FLOOR = 9,
	WOOD_BRIDGE = 10,
	DUNGEON_FLOOR = 11,
	DUNGEON_WALL = 12,
	SAND = 13,
}

enum Weather {
	CLEAR = 0,
	CLOUDY = 1,
	RAIN = 2,
	STORM = 3,
	FOG = 4,
	SNOW = 5,
	WIND = 6,
}

enum Difficulty {
	CALM = 0,
	NORMAL = 1,
	HARD = 2,
	CUSTOM = 3,
}

enum ItemCategory {
	RESOURCE = 0,
	MATERIAL = 1,
	TOOL = 2,
	WEAPON = 3,
	ARMOR = 4,
	FOOD = 5,
	DRINK = 6,
	POTION = 7,
	QUEST = 8,
	ARTIFACT = 9,
}

enum PropType {
	NONE = 0,
	OAK_TREE = 1,
	PINE_TREE = 2,
	SNOW_TREE = 3,
	SWAMP_TREE = 4,
	BERRY_BUSH = 5,
	HERB_PLANT = 6,
	MUSHROOM_PATCH = 7,
	ROCK_NODE = 8,
	IRON_ORE = 9,
	CRYSTAL_NODE = 10,
	CLAY_NODE = 11,
	SAND_NODE = 12,
	STICK_PICKUP = 13,
	STONE_PICKUP = 14,
	FIBER_PLANT = 15,
	ANCIENT_PILLAR = 16,
	ANCIENT_ARCH = 17,
	WATER_SPRING = 18,
	LORE_NOTE = 19,
	SHRINE_FOREST = 20,
	SHRINE_SWAMP = 21,
	SHRINE_ECHO = 22,
	STUMP = 23,
	FLOWER_PATCH = 24,
	FALLEN_LOG = 25,
	DEAD_TREE = 26,
}

enum BuildType {
	NONE = 0,
	FOUNDATION = 1,
	WOOD_WALL = 2,
	STONE_WALL = 3,
	DOOR = 4,
	FENCE = 5,
	CAMPFIRE = 6,
	TORCH = 7,
	CHEST = 8,
	BED = 9,
	WORKBENCH = 10,
	FURNACE = 11,
	ANVIL = 12,
	ALCHEMY_TABLE = 13,
	FARM_PLOT = 14,
}

static func get_difficulty_modifiers(diff: int, custom: Dictionary = {}) -> Dictionary:
	match diff:
		Difficulty.CALM:
			return {
				"hunger_rate": 0.55,
				"thirst_rate": 0.55,
				"fatigue_rate": 0.6,
				"enemy_dmg": 0.55,
				"enemy_hp": 0.75,
				"gather_mult": 1.4,
				"death_drop_ratio": 0.0,
			}
		Difficulty.HARD:
			return {
				"hunger_rate": 1.35,
				"thirst_rate": 1.35,
				"fatigue_rate": 1.25,
				"enemy_dmg": 1.45,
				"enemy_hp": 1.3,
				"gather_mult": 0.85,
				"death_drop_ratio": 0.4,
			}
		Difficulty.CUSTOM:
			return {
				"hunger_rate": clampf(float(custom.get("hunger_rate", 1.0)), 0.25, 2.0),
				"thirst_rate": clampf(float(custom.get("thirst_rate", 1.0)), 0.25, 2.0),
				"fatigue_rate": clampf(float(custom.get("fatigue_rate", 1.0)), 0.25, 2.0),
				"enemy_dmg": clampf(float(custom.get("enemy_dmg", 1.0)), 0.25, 2.5),
				"enemy_hp": clampf(float(custom.get("enemy_hp", 1.0)), 0.4, 2.0),
				"gather_mult": clampf(float(custom.get("gather_mult", 1.0)), 0.5, 2.0),
				"death_drop_ratio": clampf(float(custom.get("death_drop_ratio", 0.2)), 0.0, 0.6),
			}
		_:
			return {
				"hunger_rate": 1.0,
				"thirst_rate": 1.0,
				"fatigue_rate": 1.0,
				"enemy_dmg": 1.0,
				"enemy_hp": 1.0,
				"gather_mult": 1.0,
				"death_drop_ratio": 0.2,
			}
